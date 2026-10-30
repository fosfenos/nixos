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

    outputs."Dell Inc. DELL S2421HN D9QSF14" = {
      mode = {
        width = 1920;
        height = 1080;
        refresh = 74.973;
      };
      scale = 1.0;
    };

    outputs."PNP(HB@) HBTV-42D03FD 0x000003E9" = {
      enable = false;
      mode = {
        width = 1920;
        height = 1080;
        refresh = 60.000;
      };
      scale = 1.0;
    };
  };
}
