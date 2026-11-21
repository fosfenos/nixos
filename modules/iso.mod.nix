{ inputs, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkForce;
in
{
  flake.nixosModules.iso = {
    imports = singleton <| inputs.nixpkgs + /nixos/modules/installer/cd-dvd/iso-image.nix;

    isoImage.makeEfiBootable = true;
    isoImage.makeUsbBootable = true;

    hardware.enableAllHardware = true;
    hardware.enableAllFirmware = false;
    hardware.enableRedistributableFirmware = true;

    boot.supportedFilesystems = singleton "btrfs";

    users.users.root.initialHashedPassword = "";
    users.users.root.hashedPasswordFile = mkForce null;
    services.getty.autologinUser = "root";

    # A live image holds no secrets; the installed server keeps it off.
    boot.initrd.systemd.emergencyAccess = mkForce true;

    services.greetd.enable = mkForce false;
  };
}
