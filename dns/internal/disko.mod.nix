{
  inputs,
  lib,
  node,
  ...
}:
let
  inherit (lib.lists) singleton;
in
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS.imports = singleton inputs.disko.nixosModules.disko;
}
