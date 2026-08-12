{ lib, config, ... }:
let
  inherit (lib.lists) singleton;
in
{
  imports = singleton ../../home.nix;

  host.wallpaper = "${config.home.homeDirectory}/cornucopia/pictures/wallpapers/utena2.jpg";

  xdg.userDirs = {
    documents = "${config.home.homeDirectory}/cornucopia/documents";
    music = "${config.home.homeDirectory}/cornucopia/music";
    pictures = "${config.home.homeDirectory}/cornucopia/pictures";

    extraConfig.PROJECTS = "${config.home.homeDirectory}/cornucopia/projects";
  };

  xdg.dataFile."Steam".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/cornucopia/games/pc/steam";

  programs.niri.settings = {
    layout.gaps = 8;
    layout.struts = {
      left = 16;
      right = 16;
      top = 16;
      bottom = 16;
    };

    outputs."HDMI-A-4" = {
      mode = {
        width = 1920;
        height = 1080;
        refresh = 74.973;
      };
      scale = 1.0;
      position = {
        x = 0;
        y = 0;
      };
    };

    outputs."HDMI-A-3" = {
      enable = false;
      mode = {
        width = 1920;
        height = 1080;
        refresh = 60.000;
      };
      scale = 1.0;
      position = {
        x = 1920;
        y = 0;
      };
    };
  };
}
