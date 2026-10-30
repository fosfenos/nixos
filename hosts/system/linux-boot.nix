{ lib, ... }:
let
  inherit (lib.modules) mkDefault;
in
{
  boot.initrd.systemd.emergencyAccess = mkDefault true;

  boot.loader.systemd-boot.enable = mkDefault true;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.kernelParams = [
    "pci=noaer"
  ];
}
