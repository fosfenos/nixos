{ config, lib, ... }:
let
  inherit (lib.attrsets) genAttrs;
  inherit (lib.lists) singleton;
  inherit (lib.trivial) const flip;
in
{
  flake.homeModules.desktop = config.flake.homeModules.torrent-client;
  flake.homeModules.torrent-client =
    { pkgs, ... }:
    {
      packages = singleton pkgs.qbittorrent;

      xdg.mime-apps.default-applications = flip genAttrs (const "org.qbittorrent.qBittorrent.desktop") [
        "application/x-bittorrent"
        "x-scheme-handler/magnet"
      ];
    };
}
