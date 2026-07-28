{
  lib,
  inputs,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkForce mkIf;
  inherit (lib.options) mkEnableOption;
in
{
  imports = singleton <| inputs.nixpkgs + /nixos/modules/installer/cd-dvd/iso-image.nix;

  options.iso.enable = mkEnableOption "building this configuration as a live ISO image";

  config = mkIf config.iso.enable {
    isoImage.makeEfiBootable = true;
    isoImage.makeUsbBootable = true;

    hardware.enableAllHardware = true;
    hardware.enableAllFirmware = false;
    hardware.enableRedistributableFirmware = true;

    environment.systemPackages = [
      pkgs.bcachefs-tools
      pkgs.btrfs-progs
    ];

    boot.supportedFilesystems = [
      "bcachefs"
      "btrfs"
    ];

    boot.kernelModules = [
      "bcachefs"
      "btrfs"
    ];

    users.users.root.initialHashedPassword = "";
    users.users.root.hashedPasswordFile = mkForce null;
    services.getty.autologinUser = "root";

    persist.enable = mkForce false;
    services.greetd.enable = mkForce false;
  };
}
