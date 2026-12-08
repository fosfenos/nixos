{ config, lib, ... }:
let
  inherit (lib.lists) remove;
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.emulated-systems;
  flake.nixosModules.emulated-systems =
    { config, ... }:
    {
      boot.binfmt.emulatedSystems = remove config.nixpkgs.hostPlatform.system [
        "aarch64-linux"
        "riscv64-linux"
        "x86_64-linux"
      ];
    };
}
