{
  buildEmacs,
  neomacs,
  writeShellScriptBin,
  symlinkJoin,
  makeDesktopItem,
  coreutils,
  lib,
  stdenv,
  callPackage,
}:
{
  package ? neomacs,
  plugins ? [ ],
  fontPackages ? [ ],
  extraRuntimePrefixes ? [ ],
}:
let
  configured = buildEmacs {
    package = package.overrideAttrs (old: {
      postInstall = (old.postInstall or "") + ''
        cp ${./site-start.el} $out/share/emacs/site-lisp/site-start.el
      '';
    });
    inherit plugins fontPackages extraRuntimePrefixes;
  };
  nativeDisplay = lib.optionalString stdenv.hostPlatform.isDarwin ''
    # The native Cocoa display is identified by the local hostname.
    unset WAYLAND_DISPLAY
    export DISPLAY=$(/bin/hostname)
  '';
  editor = writeShellScriptBin "neomacs" ''
    initDirectory="''${XDG_CONFIG_HOME:-$HOME/.config}/neomacs"
    ${coreutils}/bin/mkdir -p "$initDirectory"
    export RAPTURE_NEOMACS_STARTUP=1
    ${nativeDisplay}
    exec ${configured}/bin/emacs --init-directory="$initDirectory" \
      --no-init-file "$@"
  '';
  client = writeShellScriptBin "neomacsclient" ''
    ${nativeDisplay}
    exec ${package}/bin/neomacsclient --socket-name=neomacs \
      --alternate-editor=${coreutils}/bin/false "$@"
  '';
  desktop = makeDesktopItem {
    name = "neomacs";
    desktopName = "Neoemacs";
    exec = "${editor}/bin/neomacs %F";
    icon = "neomacs";
    categories = [
      "Development"
      "TextEditor"
    ];
  };
  mkApp = callPackage ./neomacs-darwin-app.nix { };
  icon = "${package}/Applications/neomacs.app/Contents/Resources/neomacs.icns";
  applications = [
    (mkApp {
      name = "Neoemacs";
      identifier = "neomacs";
      executable = "${editor}/bin/neomacs";
      inherit icon;
    })
    (mkApp {
      name = "Neoemacs Client";
      identifier = "neomacs-client";
      executable = "${client}/bin/neomacsclient";
      arguments = [
        "--create-frame"
        "--no-wait"
      ];
      inherit icon;
    })
  ];
in
symlinkJoin {
  name = "rapture-neomacs";
  paths = [
    editor
    client
  ]
  ++ (if stdenv.hostPlatform.isDarwin then applications else [ desktop ]);
  postBuild = lib.optionalString stdenv.hostPlatform.isLinux ''
    mkdir -p $out/share/icons
    cp -r ${package}/share/icons/* $out/share/icons/
  '';
  passthru = {
    inherit configured;
    inherit (configured) fontPackages;
  };
  meta = {
    description = "Independent Neoemacs instance with Rapture plugins";
    platforms = [
      "x86_64-linux"
      "aarch64-darwin"
    ];
    mainProgram = "neomacs";
  };
}
