{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkDefault;
in
{
  flake.nixosModules.base = config.flake.nixosModules.linux-boot;
  flake.nixosModules.linux-boot = {
    boot.initrd.systemd.emergencyAccess = mkDefault true;

    boot.loader.systemd-boot.enable = mkDefault true;
    # No kernel command line editing from the boot menu.
    boot.loader.systemd-boot.editor = false;
    boot.loader.efi.canTouchEfiVariables = true;

    boot.kernelParams = singleton "pci=noaer";
  };
}
