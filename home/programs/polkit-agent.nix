{
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.meta) getExe';
in
{
  systemd.user.services.polkit-agent = {
    Unit = {
      Description = "Polkit authentication agent";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
      Requisite = [ "graphical-session.target" ];
    };

    Install.WantedBy = [ "niri.service" ];

    Service = {
      ExecStart = getExe' pkgs.kdePackages.polkit-kde-agent-1 "polkit-kde-authentication-agent-1";
      Restart = "on-failure";
    };
  };
}
