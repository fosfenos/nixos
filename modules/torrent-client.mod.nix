{ lib, ... }:
let
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  flake.homeModules.desktop =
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
