top@{ lib, ... }:
let
  inherit (lib.attrsets) genAttrs;
  inherit (lib.dns) concatMapTree;
  inherit (lib.lists) singleton;
  inherit (lib.strings) replaceStrings;
  inherit (lib.trivial) const;
in
{
  # The LAN's DNS server: answers `home.arpa` from the DNS tree and forwards
  # everything else over DoT, so devices outside this flake reach these names too.
  flake.dns.arpa.home.sibila.SYSTEM =
    { config, node, ... }:
    {
      networking.firewall =
        genAttrs [
          "allowedTCPPorts"
          "allowedUDPPorts"
        ]
        <| const
        <| singleton 53;

      services.unbound = {
        enable = true;

        # This machine keeps resolving through resolved and `/etc/hosts`.
        resolveLocalQueries = false;

        settings.server = {
          interface = node.A ++ node.AAAA;

          access-control = [
            "10.0.0.0/8 allow"
            "172.16.0.0/12 allow"
            "192.168.0.0/16 allow"
            "fc00::/7 allow"
            "fe80::/10 allow"
          ];

          # Names missing from the tree are NXDOMAIN, never asked upstream.
          local-zone = singleton ''"home.arpa." static'';

          local-data =
            top.config.flake.dns.arpa.home
            |> concatMapTree ({ RECORDS, ... }: RECORDS)
            |> map (record: "'${record}'");

          local-data-ptr =
            top.config.flake.dns.arpa.home
            |> concatMapTree (
              {
                A,
                AAAA,
                HOSTNAME,
                ...
              }:
              A ++ AAAA |> map (address: ''"${address} ${HOSTNAME}"'')
            );
        };

        settings.forward-zone = singleton {
          name = ''"."'';
          forward-tls-upstream = true;
          # resolved's `address#name` is unbound's `address@port#name`.
          forward-addr =
            config.networking.nameservers |> map (replaceStrings (singleton "#") (singleton "@853#"));
        };
      };
    };
}
