# Home Manager: installs the app and starts it with the desktop.
{ self }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.iroh-proxy-monitor;
in
{
  options.services.iroh-proxy-monitor = {
    enable = lib.mkEnableOption "the iroh-proxy tray monitor";
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      description = "The package to run.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];
    systemd.user.services.iroh-proxy-monitor = {
      Unit = {
        Description = "iroh-proxy tray monitor";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = lib.getExe cfg.package;
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
