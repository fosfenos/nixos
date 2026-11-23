top@{ lib, self, ... }:
let
  inherit (lib.attrsets) attrValues;
  inherit (lib.lists) elem foldl' singleton;
  inherit (lib.trivial) flip;
in
{
  flake.dns.arpa.home.antigona = {
    SSH_HOST_KEY = (import ../../entities.nix).hosts.antigona;

    SYSTEM =
      { config, ... }:
      {
        imports = [
          top.config.flake.nixosModules.base
          top.config.flake.nixosModules.desktop
          top.config.flake.nixosModules.secureboot
        ];

        programs.nh.flake = "${config.users.users.andi.home}/nixos";

        # Keep every flake input source in the system closure, so `nh clean`
        # never collects them and rebuilds keep working offline.
        system.extraDependencies =
          let
            collect =
              collected: parent:
              (parent.inputs or { })
              |> attrValues
              |> flip foldl' collected (
                collected: child:
                if elem "${child}" collected then collected else collect (singleton "${child}" ++ collected) child
              );
          in
          collect [ ] self;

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
                "fmask=0077"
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
