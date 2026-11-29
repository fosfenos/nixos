{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.base = config.flake.nixosModules.disko;
  flake.nixosModules.disko.imports = singleton inputs.disko.nixosModules.disko;
}
