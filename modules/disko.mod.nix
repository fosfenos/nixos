{ inputs, lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.base.imports = singleton inputs.disko.nixosModules.disko;
}
