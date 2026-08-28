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

  network.firewall.allowedTCPPorts = singleton 8096;
}
