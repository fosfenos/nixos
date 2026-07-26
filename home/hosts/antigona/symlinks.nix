{ config, lib, ... }:
let
  inherit (lib.attrsets) genAttrs;
  dirs = [
    "animes"
    "books"
    "documents"
    "films"
    "games"
    "music"
    "pictures"
    "projects"
  ];
in
{
  home.file = genAttrs dirs (name: {
    source = config.lib.file.mkOutOfStoreSymlink "/mnt/cornucopia/disk0/andi/${name}";
  });

  xdg.dataFile."keepassxc".source = config.lib.file.mkOutOfStoreSymlink "/etc/keepassxc";
  xdg.dataFile."Steam".source =
    config.lib.file.mkOutOfStoreSymlink "/mnt/cornucopia/disk0/andi/games/pc/steam";
}
