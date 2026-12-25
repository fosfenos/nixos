{
  inputs,
  lib,
  node,
  ...
}:
let
  inherit (lib.modules) mkAliasOptionModule;
in
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS.imports = [
    inputs.nixos-facter.nixosModules.facter
    (mkAliasOptionModule [ "hardware" "report" ] [ "facter" "reportPath" ])
  ];
}
