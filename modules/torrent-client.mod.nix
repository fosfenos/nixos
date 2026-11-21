{ lib, ... }:
let
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      home.xdg.mime-apps.default-applications =
        flip genAttrs (const "org.qbittorrent.qBittorrent.desktop")
          [
            "application/x-bittorrent"
            "x-scheme-handler/magnet"
          ];

      home.packages = [
        pkgs.qbittorrent
      ];
    };
}
