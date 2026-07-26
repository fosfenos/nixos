{ config, ... }:
{
  imports = [
    ../home.nix
    ../programs/lock.nix
  ];

  host.wallpaper = "${config.home.homeDirectory}/pictures/wallpapers/akari.jpg";

  programs.niri.settings = {
    layout.gaps = 8;
    layout.struts = {
      left = 16;
      right = 16;
      top = 16;
      bottom = 16;
    };

    outputs."eDP-1" = {
      mode = {
        width = 1366;
        height = 768;
        refresh = 60.016;
      };
      scale = 1.0;
      position = {
        x = 0;
        y = 0;
      };
    };
  };
}
