{ pkgs }:

let
  plugin = pkgs.rapture.mkPlugin {
    name = "bundle-eval";
    src = builtins.toFile "plugin.org" ''
      * Configuration
      #+begin_src emacs-lisp
      (use-package @package@)
      (setq shell-file-name "@shell@")
      #+end_src
    '';
    vars = {
      package = "dash";
      shell = "${pkgs.bash}/bin/bash";
    };
  };
  bundle = pkgs.rapture.buildEmacs {
    plugins = [ plugin ];
    package = pkgs.emacs-nox;
  };
in
# Force the complete bundle evaluation without building Emacs in this check.
pkgs.writeText "rapture-bundle-eval" (builtins.unsafeDiscardStringContext bundle.drvPath)
