{ lib, config, ... }:
let
  inherit (lib.lists) singleton;
in
{
  imports = singleton ../../home.nix;

  host.wallpaper = "${config.home.homeDirectory}/pictures/wallpapers/utena2.jpg";

  programs.niri.settings = {
    layout.gaps = 8;
    layout.struts = {
      left = 16;
      right = 16;
      top = 16;
      bottom = 16;
    };

    outputs."HDMI-A-3" = {
      mode = {
        width = 1920;
        height = 1080;
      };
      scale = 1.0;
      position = {
        x = 0;
        y = 0;
      };
    };
  };
}
