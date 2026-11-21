{ inputs, lib, ... }:
let
  inherit (lib.modules) mkAliasOptionModule;
in
{
  flake.nixosModules.base.imports = [
    inputs.nixos-facter.nixosModules.facter
    (mkAliasOptionModule [ "hardware" "report" ] [ "facter" "reportPath" ])
  ];
}
