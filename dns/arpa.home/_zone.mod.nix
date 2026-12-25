{ lib, node, ... }:
let
  inherit (lib.lists) singleton;
in
{
  SOA = {
    mname = node.sibila.FQDN;
    rname = node.FQDN ++ singleton "hostmaster";
    serial = 2026121800; # Bump on edit (YYYYMMDDnn).
    refresh = "2h";
    retry = "15m";
    expire = "2w";
    minimum = "1h";
  };

  NS = node.sibila.FQDN;

  NIXOS.system.services.resolver.hickory-dns.zones = singleton node;
  ROOT.internal.base.NIXOS = node.NIXOS;
}
