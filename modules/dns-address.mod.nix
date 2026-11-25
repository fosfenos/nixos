{ lib, ... }:
let
  inherit (lib.attrsets) listToAttrs;
  inherit (lib.lists) imap1;
  inherit (lib.modules) mkIf;
in
{
  # A machine answers on the addresses of its DNS records even if DHCP leases
  # another one. DHCP stays on for the gateway and the resolvers.
  flake.nixosModules.base =
    { config, node, ... }:
    let
      # The home network is a /24.
      addresses = map (address: "${address}/24") node.A;
    in
    {
      networking.networkmanager.ensureProfiles.profiles.wired = mkIf (addresses != [ ]) {
        connection = {
          id = "wired";
          type = "ethernet";
          autoconnect-priority = 10;
        };

        ipv4 = {
          method = "auto";
        }
        // listToAttrs (
          imap1 (index: address: {
            name = "address${toString index}";
            value = address;
          }) addresses
        );

        ipv6.method = "auto";
      };

      # NetworkManager starts before ensureProfiles writes `wired`: without this it would bring
      # the interface up with its generated DHCP-only "Wired connection 1" and keep it.
      networking.networkmanager.settings.main.no-auto-default = mkIf (addresses != [ ]) "*";

      # Remote unlock in stage 1 reaches the same address.
      boot.initrd.systemd.network.networks."10-wired".address = mkIf (
        addresses != [ ] && config.boot.initrd.systemd.network.enable
      ) addresses;
    };
}
