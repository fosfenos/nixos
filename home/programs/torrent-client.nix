{ lib, pkgs, ... }:
let
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  xdg.mimeApps.defaultApplications = flip genAttrs (const "org.qbittorrent.qBittorrent.desktop") [
    "application/x-bittorrent"
    "x-scheme-handler/magnet"
  ];

  home.packages = [
    pkgs.qbittorrent
  ];
}
