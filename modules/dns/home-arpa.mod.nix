top@{ lib, ... }:
let
  inherit (lib.attrsets) mapAttrs zipAttrsWith;
  inherit (lib.dns) concatMapTree;
  inherit (lib.lists)
    concatLists
    filter
    last
    map
    singleton
    ;
  inherit (lib.strings) hasPrefix splitString;
in
{
  flake.dns.arpa.home =
    { config, ... }:
    {
      SOA = {
        mname = config.sibila.FQDN;
        rname = config.FQDN ++ singleton "hostmaster";
        serial = 2026121800; # Bump on edit (YYYYMMDDnn).
        refresh = "2h";
        retry = "15m";
        expire = "2w";
        minimum = "1h";
      };

      NS = config.sibila.FQDN;
    };

  flake.dns.arpa.in-addr."192"."168"."0" =
    let
      sibila = top.config.flake.dns.arpa.home.sibila;
    in
    {
      SOA = {
        mname = sibila.FQDN;
        rname = top.config.flake.dns.arpa.home.FQDN ++ singleton "hostmaster";
        serial = 2026121800;
        refresh = "2h";
        retry = "15m";
        expire = "2w";
        minimum = "1h";
      };

      NS = sibila.FQDN;
    }
    // (
      top.config.flake.dns.arpa.home
      |> concatMapTree (
        { A, FQDN, ... }:
        A
        |> filter (hasPrefix "192.168.0.")
        |> map (ip: {
          ${ip |> splitString "." |> last} = singleton FQDN;
        })
      )
      |> zipAttrsWith (_: concatLists)
      |> mapAttrs (_: PTR: { inherit PTR; })
    );

  flake.nixosModules.base = top.config.flake.nixosModules.resolver-home-arpa;
  flake.nixosModules.resolver-home-arpa = {
    system.services.resolver.hickory-dns.zones = [
      top.config.flake.dns.arpa.home
      top.config.flake.dns.arpa.in-addr."192"."168"."0"
    ];
  };
}
