{ config, lib, ... }:
let
  inherit (lib.attrsets) zipAttrsWith;
  inherit (lib.lists)
    concatLists
    concatMap
    filter
    last
    ;
in
{
  flake.nixosModules.base.networking.hosts =
    config.flake.dns.SYSTEMS
    |> filter ({ A, ... }: A != [ ])
    |> concatMap (
      {
        A,
        FQDN,
        HOSTNAME,
        ...
      }:
      map (address: {
        ${address} = [
          HOSTNAME
          (last FQDN)
        ];
      }) A
    )
    |> zipAttrsWith (_: concatLists);
}
