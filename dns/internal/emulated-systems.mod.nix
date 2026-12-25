{ lib, node, ... }:
let
  inherit (lib.lists) remove;
in
{
  PARENT.desktop.NIXOS = node.NIXOS;
  NIXOS =
    { config, ... }:
    {
      boot.binfmt.emulatedSystems = remove config.nixpkgs.hostPlatform.system [
        "aarch64-linux"
        "riscv64-linux"
        "x86_64-linux"
      ];
    };
}
