{
  config,
  lib,
  node,
  ...
}:
let
  inherit (lib.lists) singleton;

  home = config.flake.dns.arpa.home;
  sibila = home.sibila;
in
{
  SOA = {
    mname = sibila.FQDN;
    rname = home.FQDN ++ singleton "hostmaster";
    serial = 2026121800; # Bump on edit (YYYYMMDDnn).
    refresh = "2h";
    retry = "15m";
    expire = "2w";
    minimum = "1h";
  };

  NS = sibila.FQDN;

  NIXOS.system.services.resolver.hickory-dns.zones = singleton node;
  ROOT.internal.base.NIXOS = node.NIXOS;
}
