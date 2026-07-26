{ lib, config, ... }:
let
  inherit (lib.lists) singleton;
in
{
  imports = singleton ../home.nix;

  host.wallpaper = "${config.home.homeDirectory}/pictures/wallpapers/utena2.jpg";

  programs.niri.settings = {
    layout.gaps = 8;
    layout.struts = {
      left = 28;
      right = 28;
      top = 28;
      bottom = 28;
    };

    outputs."DP-1" = {
      mode = {
        width = 1920;
        height = 1080;
        refresh = 60.000;
      };
      scale = 1.0;
      position = {
        x = 0;
        y = 0;
      };
    };
  };
}
