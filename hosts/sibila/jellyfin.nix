{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  services.jellyfin.enable = true;

  systemd.services.jellyfin.serviceConfig.SupplementaryGroups = [
    "render"
    "video"
    "media"
  ];

  networking.firewall.allowedTCPPorts = singleton 8096;
}
