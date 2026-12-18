top@{ inputs, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.strings) concatStringsSep;

  entities = import ../../entities.nix;
in
{
  flake.dns.arpa.home.sibila = {
    A = "192.168.0.250";
    SSH_HOST_KEY = entities.hosts.sibila;
    INITRD_SSH_HOST_KEY = entities.initrd.sibila;

    SYSTEM =
      { config, ... }:
      {
        imports = [
          top.config.flake.nixosModules.server
          top.config.flake.nixosModules.secureboot

          inputs.vpn-confinement.nixosModules.default
        ];

        boot.initrd.availableKernelModules = [
          "r8152"
          "r8169"
        ];

        security.lockKernelModules = true;

        # Loaded at boot so they stay available after module loading is locked
        # (including USB Ethernet and external drives hotplugged after boot).
        boot.kernelModules = [
          "r8152"
          "uas"
          "usb_storage"
          "wireguard"
        ];

        secrets.password.file = ./password.age;
        users.users.root.hashedPasswordFile = config.secrets.password.path;

        users.groups.media = { };
        users.users.andi.extraGroups = singleton "media";

        users.users.andi.openssh.authorizedKeys.keys =
          config.users.users.root.openssh.authorizedKeys.keys
          ++ singleton ''restrict,command="internal-sftp ${concatStringsSep " " config.services.openssh.sftpFlags}" ${entities.sshfs.antigona}'';
        services.openssh.sftpFlags = singleton "-u 0002";

        fileSystems."/srv/external0" = {
          device = "/dev/disk/by-uuid/f213d245-9603-439b-9f7a-9bdd42b7120f";
          fsType = "ext4";

          options = singleton "nofail";
        };

        fileSystems."/srv/external1" = {
          device = "/dev/disk/by-uuid/cd40d1bb-ddea-4fa2-a7c8-8ca543e2cfa7";
          fsType = "ext4";

          options = singleton "nofail";
        };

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
              mountOptions = [
                "fmask=0177"
                "dmask=0077"
              ];
            };
          };

          content.partitions."luks" = {
            priority = 200;
            size = "100%";

            content = {
              type = "luks";
              name = "sibila-root";
              settings.allowDiscards = true;

              content = {
                type = "filesystem";
                format = "btrfs";
                mountpoint = "/";
                mountOptions = [
                  "compress=zstd"
                  "noatime"
                ];
              };
            };
          };
        };

        hardware.report = ./report.json;
        system.stateVersion = "25.11";
      };
  };
}
