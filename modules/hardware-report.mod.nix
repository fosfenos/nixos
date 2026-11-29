{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.modules) mkAliasOptionModule;
in
{
  flake.nixosModules.base = config.flake.nixosModules.hardware-report;
  flake.nixosModules.hardware-report.imports = [
    inputs.nixos-facter.nixosModules.facter
    (mkAliasOptionModule [ "hardware" "report" ] [ "facter" "reportPath" ])
  ];
}
