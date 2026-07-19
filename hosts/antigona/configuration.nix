{
  lib,
  inputs,
  config,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkAliasOptionModule mkForce;
in
{
  imports = [
    inputs.nixos-facter.nixosModules.facter
    (mkAliasOptionModule [ "hardware" "report" ] [ "facter" "reportPath" ])

    ../system
  ];

  networking.hostName = "antigona";

  age.identityPaths = singleton "/etc/ssh/ssh_host_ed25519_key";

  secrets.password.file = ./password.age;
  users.users.root.hashedPasswordFile = config.secrets.password.path;

  persist.enable = true;

  disko.devices.disk."main" = {
    device = "/dev/disk/by-id/ata-HP_SSD_S700_120GB_HBSA10100305037";
    type = "disk";

    content.type = "gpt";

    content.partitions."boot" = {
      priority = 100;
      size = "1G";
      type = "EF00";

      content.type = "filesystem";
      content = {
        format = "vfat";
        mountpoint = "/boot";
      };
    };

    content.partitions."bcachefs" = {
      priority = 200;
      size = "100%";

      content.type = "bcachefs";
      content.filesystem = config.persist.filesystemName;
      content.label = "ssd.sata";
    };
  };

  fileSystems."/home" = {
    device = "/dev/disk/by-uuid/6776ac49-83ec-4621-a7fb-760ed11c44e5";
    fsType = "ext4";
  };

  zramSwap.enable = true;

  hardware.report = ./report.json;
  system.stateVersion = "25.11";
}
