{
  lib,
  inputs,
  config,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkAliasOptionModule;
in
{
  imports = [
    inputs.nixos-facter.nixosModules.facter
    (mkAliasOptionModule [ "hardware" "report" ] [ "facter" "reportPath" ])

    ../system
    ./laptop.nix
  ];

  networking.hostName = "sibila";

  boot.initrd.availableKernelModules.e1000e = true;

  age.identityPaths = singleton "/media/key/.secrets.key";

  secrets.password.file = ./password.age;
  users.users.root.hashedPasswordFile = config.secrets.password.path;

  secrets.andiPassword.file = ./andi-password.age;
  users.users.andi.hashedPasswordFile = config.secrets.andiPassword.path;

  persist.enable = true;
  persist.passwordFile = "/media/key/.bcachefs.key";

  persist.mountpoints = [
    "/home/andi/animes"
    "/home/andi/books"
    "/home/andi/documents"
    "/home/andi/films"
    "/home/andi/games"
    "/home/andi/music"
    "/home/andi/nixos"
    "/home/andi/pictures"
    "/home/andi/projects"
    "/home/andi/videos"
    "/home/andi/.ssh"
    "/home/andi/.local/share/keepassxc"
  ];

  disko.devices.disk."main" = {
    device = "/dev/disk/by-id/wwn-0x5001b448b1115ce3";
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
      content = {
        filesystem = config.persist.filesystemName;
        label = "ssd.sata";
      };
    };
  };

  hardware.report = ./report.json;
  system.stateVersion = "25.11";
}
