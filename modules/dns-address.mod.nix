top@{ lib, ... }:
let
  inherit (lib.attrsets) listToAttrs;
  inherit (lib.lists) concatMap filter imap1;
  inherit (lib.modules) mkIf;
in
{
  # A machine answers on the addresses of its DNS records even if DHCP leases
  # another one. DHCP stays on for the gateway and the resolvers.
  flake.nixosModules.base =
    { config, ... }:
    let
      # The home network is a /24.
      addresses =
        top.config.flake.dns.SYSTEMS
        |> filter ({ HOSTNAME, ... }: HOSTNAME == config.networking.fqdn)
        |> concatMap ({ A, ... }: A)
        |> map (address: "${address}/24");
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

      # Remote unlock in stage 1 reaches the same address.
      boot.initrd.systemd.network.networks."10-wired".address = mkIf (
        addresses != [ ] && config.boot.initrd.systemd.network.enable
      ) addresses;
    };
}
