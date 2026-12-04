{ pkgs }:
let
  plugin = pkgs.rapture.mkPlugin {
    name = "neomacs-startup-test";
    src = pkgs.writeText "config.org" ''
      * Configuration
      #+begin_src emacs-lisp :tangle yes
      (defvar rapture-neomacs-test-started nil)
      (add-hook 'after-init-hook
                (lambda () (setq rapture-neomacs-test-started t)))
      #+end_src
    '';
  };
  package = pkgs.rapture.buildNeomacs { plugins = [ plugin ]; };
  evilPlugin = pkgs.rapture.mkPlugin {
    name = "neomacs-evil-test";
    src = pkgs.writeText "config.org" ''
      * Configuration
      #+begin_src emacs-lisp :tangle yes
      (use-package evil
        :init (setq evil-want-minibuffer t)
        :config (evil-mode 1))
      #+end_src
    '';
  };
  minibufferCases = [
    {
      name = "Neoemacs with Evil";
      command = "${pkgs.rapture.buildNeomacs { plugins = [ evilPlugin ]; }}/bin/neomacs";
      wantInsertHook = true;
    }
    {
      name = "GNU Emacs with Evil";
      command = "${pkgs.rapture.buildEmacs {
        plugins = [ evilPlugin ];
        package = pkgs.emacs-nox;
      }}/bin/emacs --load default";
      wantInsertHook = false;
    }
  ];
in
pkgs.runCommand "rapture-neomacs-startup"
  {
    __impureHostDeps = pkgs.lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
      "/usr/bin/codesign"
    ];
  }
  ''
    export HOME=$TMPDIR/home
    export XDG_CONFIG_HOME=$HOME/config
    mkdir -p "$HOME"
    echo '(error "Primary Emacs init must remain isolated")' > "$HOME/.emacs"
    test ! -e ${package}/bin/emacs
    test -f ${pkgs.neomacs}/nix-support/setup-hook
    test -x ${package}/bin/neomacsclient
    ${package}/bin/neomacs --batch --eval \
      '(unless (and rapture-neomacs-test-started (string-suffix-p "/neomacs/" user-emacs-directory)) (error "Rapture startup or state isolation failed"))'
    ${pkgs.lib.concatMapStringsSep "\n" (test: ''
      ${test.command} --batch --eval \
        '(let ((insert-hook (memq (quote evil-insert-state) minibuffer-setup-hook)))
           (unless (and (featurep (quote evil))
                        (memq (quote evil-initialize) minibuffer-setup-hook))
             (error "${test.name}: Evil minibuffer setup is missing"))
           (unless (eq (not (null insert-hook)) ${if test.wantInsertHook then "t" else "nil"})
             (error "${test.name}: unexpected minibuffer insert hook"))
           (when insert-hook
             (unless (memq (quote evil-insert-state)
                           (cdr (memq (quote evil-initialize) minibuffer-setup-hook)))
               (error "${test.name}: insert hook must follow Evil initialization"))))'
    '') minibufferCases}
    ${pkgs.lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
      /usr/bin/codesign --verify --deep --strict ${pkgs.neomacs}/Applications/neomacs.app
      test -x "${package}/Applications/Neoemacs.app/Contents/MacOS/launcher"
      test -x "${package}/Applications/Neoemacs Client.app/Contents/MacOS/launcher"
      for entry in 'Neoemacs:neomacs' 'Neoemacs Client:neomacs-client'; do
        name="''${entry%:*}"
        identifier="''${entry#*:}"
        ${pkgs.python3}/bin/python3 - "${package}/Applications/$name.app/Contents/Info.plist" "$name" "$identifier" <<'PY'
      import plistlib, sys
      from pathlib import Path
      path = Path(sys.argv[1])
      with path.open("rb") as source:
          metadata = plistlib.load(source)
      expected = {
          "CFBundleExecutable": "launcher",
          "CFBundleIconFile": "neomacs.icns",
          "CFBundleIdentifier": "org.rapture." + sys.argv[3],
          "CFBundleName": sys.argv[2],
          "CFBundlePackageType": "APPL",
      }
      assert metadata == expected, metadata
      assert (path.parent / "Resources" / metadata["CFBundleIconFile"]).is_file()
      PY
      done
      grep -F -- '--create-frame' "${package}/Applications/Neoemacs Client.app/Contents/MacOS/launcher"
      grep -F -- '--no-wait' "${package}/Applications/Neoemacs Client.app/Contents/MacOS/launcher"
      grep -F 'export DISPLAY=$(/bin/hostname)' ${package}/bin/neomacsclient
      "${package}/Applications/Neoemacs.app/Contents/MacOS/launcher" --batch --eval \
        '(unless (and rapture-neomacs-test-started (equal (getenv "DISPLAY") (system-name))) (error "Application startup or native display selection failed"))'
      ${package}/bin/neomacs --batch --eval \
        '(unless (pdumper-stats) (error "Neoemacs runtime dump was not loaded"))'
    ''}
    touch $out
  ''
