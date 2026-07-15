{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib.meta) getExe;
  inherit (lib.lists) singleton;
in
{
  home.packages = singleton pkgs.swaybg;

  systemd.user.services.swaybg = {
    Unit = {
      Description = "Wallpaper daemon";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
      Requisite = [ "graphical-session.target" ];
    };

    Install.WantedBy = [ "niri.service" ];

    Service = {
      ExecStart = "${getExe pkgs.swaybg} -i ${config.home.homeDirectory}/pictures/wallpapers/akari.jpg -m fill";
      Restart = "on-failure";
    };
  };
}
