{ config, lib, ... }:
let
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  flake.homeModules.desktop = config.flake.homeModules.torrent-client;
  flake.homeModules.torrent-client =
    { pkgs, ... }:
    {
      xdg.mime-apps.default-applications = flip genAttrs (const "org.qbittorrent.qBittorrent.desktop") [
        "application/x-bittorrent"
        "x-scheme-handler/magnet"
      ];

      packages = [
        pkgs.qbittorrent
      ];
    };
}
