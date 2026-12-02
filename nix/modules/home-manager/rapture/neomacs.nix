{
  lib,
  pkgs,
  config,
  ...
}:
let
  rapture = config.programs.rapture;
  cfg = rapture.neomacs;
in
{
  options.programs.rapture.neomacs = {
    enable = lib.mkEnableOption "Neoemacs alongside the primary Rapture editor";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.neomacs;
      description = "Neoemacs package to use as the base.";
    };
    plugins = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = rapture.plugins;
      defaultText = lib.literalExpression "config.programs.rapture.plugins";
      description = "Rapture plugins to load in Neoemacs.";
    };
    fontPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = rapture.fontPackages;
      defaultText = lib.literalExpression "config.programs.rapture.fontPackages";
      description = "Additional fonts for Neoemacs.";
    };
    finalPackage = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      description = "Neoemacs configured with the selected Rapture plugins.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = builtins.elem pkgs.stdenv.hostPlatform.system [
          "x86_64-linux"
          "aarch64-darwin"
        ];
        message = "Rapture Neoemacs requires x86_64-linux or aarch64-darwin.";
      }
    ];
    programs.rapture.neomacs.finalPackage = pkgs.rapture.buildNeomacs {
      inherit (cfg) package plugins fontPackages;
      extraRuntimePrefixes = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
        config.home.profileDirectory
        "/run/current-system/sw"
      ];
    };
    home.packages = [ cfg.finalPackage ] ++ cfg.finalPackage.fontPackages;
    xdg.desktopEntries.neomacsclient = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      name = "Neoemacs Client";
      genericName = "Text Editor";
      exec = "${cfg.finalPackage}/bin/neomacsclient --create-frame --no-wait %F";
      icon = "neomacs";
      terminal = false;
      categories = [
        "Development"
        "TextEditor"
      ];
      mimeType = [ "text/plain" ];
    };
    systemd.user.services.neomacs = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      Unit = {
        Description = "Neoemacs with Rapture";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        Type = "simple";
        ExecStart = "${cfg.finalPackage}/bin/neomacs --fg-daemon=neomacs";
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
    launchd.agents.neomacs = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      enable = true;
      config = {
        ProgramArguments = [
          "${cfg.finalPackage}/bin/neomacs"
          "--fg-daemon=neomacs"
        ];
        RunAtLoad = true;
        KeepAlive = true;
        ProcessType = "Interactive";
        LimitLoadToSessionType = "Aqua";
      };
    };
  };
}
