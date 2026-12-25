{ config, lib, ... }:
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
# Deferred submodule function so dynamic PTR child names do not force `arpa.home` during module collection.
_:
config.flake.dns.arpa.home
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
