{ config, lib, ... }:
let
  inherit (lib.attrsets) listToAttrs zipAttrsWith;
  inherit (lib.dns) concatMapTree;
  inherit (lib.lists)
    concatLists
    concatMap
    elem
    filter
    imap1
    last
    optional
    partition
    singleton
    ;
  inherit (lib.modules) mkIf;
  inherit (lib.trivial) throwIf;

  # Machines first: the first name of an address is its canonical one in reverse lookups.
  names =
    config.flake.dns
    |> concatMapTree singleton
    |> partition ({ SYSTEM, ... }: SYSTEM != null)
    |> ({ right, wrong }: right ++ wrong);

  # A CNAME to a name of the tree resolves locally to that name's addresses.
  addresses =
    visited:
    {
      A,
      AAAA,
      CNAME,
      HOSTNAME,
      ...
    }:
    if CNAME == null then
      A ++ AAAA
    else
      names
      |> filter (node: node.HOSTNAME == CNAME)
      |> concatMap (addresses <| visited ++ singleton HOSTNAME)
      |> throwIf (
        elem CNAME <| visited ++ singleton HOSTNAME
      ) "The CNAME of `${HOSTNAME}` loops back to `${CNAME}`.";
in
{
  flake.nixosModules.base = config.flake.nixosModules.dns;
  flake.nixosModules.dns.imports = [
    config.flake.nixosModules.dns-hosts
    config.flake.nixosModules.dns-address
  ];

  # HOSTS
  flake.nixosModules.dns-hosts.networking.hosts =
    names
    |> concatMap (
      {
        FQDN,
        HOSTNAME,
        SYSTEM,
        ...
      }@node:
      addresses [ ] node
      |> map (address: {
        # Only machines get a short name: other labels may repeat across domains.
        ${address} = singleton HOSTNAME ++ (optional (SYSTEM != null) <| last FQDN);
      })
    )
    |> zipAttrsWith (_: concatLists);

  # ADDRESS
  # A machine answers on the addresses of its DNS records even if DHCP leases
  # another one. DHCP stays on for the gateway and the resolvers.
  flake.nixosModules.dns-address =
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
        // (
          listToAttrs
          <| imap1 (index: address: {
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
