{ config, lib, ... }:
let
  inherit (lib.attrsets) zipAttrsWith;
  inherit (lib.lists)
    concatLists
    concatMap
    elem
    filter
    last
    optional
    partition
    singleton
    ;
  inherit (lib.trivial) throwIf;

  # Machines first: the first name of an address is its canonical one in reverse lookups.
  names =
    config.flake.dns.NAMES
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
  flake.nixosModules.base.networking.hosts =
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
        ${address} = [ HOSTNAME ] ++ optional (SYSTEM != null) (last FQDN);
      })
    )
    |> zipAttrsWith (_: concatLists);
}
