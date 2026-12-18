top@{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.dns.arpa.home.antigona = {
    A = "192.168.0.249";
    SSH_HOST_KEY = (import ../../entities.nix).hosts.antigona;

    SYSTEM =
      { config, ... }:
      {
        imports = [
          top.config.flake.nixosModules.desktop
          top.config.flake.nixosModules.secureboot
        ];

        programs.nh.flake = "${config.users.users.andi.home}/nixos";

        secrets.password.file = ./password.age;
        users.users.root.hashedPasswordFile = config.secrets.password.path;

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
              mountOptions = [
                "fmask=0177"
                "dmask=0077"
              ];
            };
          };

          content.partitions."root" = {
            priority = 200;
            size = "100%";

            content.type = "filesystem";
            content = {
              format = "btrfs";
              mountpoint = "/";
              mountOptions = [
                "compress=zstd"
                "noatime"
              ];
            };
          };
        };

        fileSystems."/mnt/cornucopia/disk0" = {
          device = "/dev/disk/by-uuid/6776ac49-83ec-4621-a7fb-760ed11c44e5";
          fsType = "ext4";

          # A failing data disk must not hold up the boot.
          options = singleton "nofail";
        };

        fileSystems."/home/andi/cornucopia" = {
          device = "/mnt/cornucopia/disk0/andi";
          fsType = "none";

          options = [
            "bind"
            "nofail"
            "x-systemd.requires-mounts-for=/mnt/cornucopia/disk0"
            "x-systemd.mkdir"
          ];
        };

        zramSwap.enable = true;

        hardware.report = ./report.json;
        system.stateVersion = "25.11";
      };
  };
}
