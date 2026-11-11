{ lib, ... }:
let
  inherit (lib.modules) mkDefault;
in
{
  boot.initrd.systemd.emergencyAccess = mkDefault true;

  boot.loader.systemd-boot.enable = mkDefault true;
  # No kernel command line editing from the boot menu.
  boot.loader.systemd-boot.editor = false;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.kernelParams = [
    "pci=noaer"
  ];
}
