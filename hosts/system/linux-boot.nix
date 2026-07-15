{ lib, ... }:
let
  inherit (lib.modules) mkDefault;
in
{
  boot.initrd.systemd = {
    enable = true;
    emergencyAccess = mkDefault true;
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.kernelParams = [
    "pci=noaer"
  ];
}
