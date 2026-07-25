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
    source = config.lib.file.mkOutOfStoreSymlink "/mnt/cornucopia/disk0/${name}";
  });
}
