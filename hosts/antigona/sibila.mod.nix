{ lib, self, ... }:
let
  inherit (lib.lists) head singleton;

  keys = import ../../keys.nix;
  # TRANSITIONAL: cross-configuration read, replaced by the DNS tree in phase 4.
  port = toString <| head self.nixosConfigurations.sibila.config.services.openssh.ports;
in
{
  flake.nixosModules.antigona =
    { pkgs, ... }:
    {
      networking.hosts."192.168.100.143" = singleton "sibila";

      programs.ssh.knownHosts.sibila = {
        hostNames = singleton "[sibila]:${port}";
        publicKey = keys.sibila;
      };

      system.fsPackages = singleton pkgs.sshfs;

      fileSystems."/mnt/cornucopia/external0" = {
        device = "andi@sibila:/srv/external0";
        fsType = "sshfs";

        options = [
          "noauto"
          "_netdev"
          "x-systemd.automount"
          "x-systemd.idle-timeout=10min"
          "x-systemd.mount-timeout=15s"
          "allow_other"
          "reconnect"
          "ServerAliveInterval=15"
          "ServerAliveCountMax=3"
          "Port=${port}"
          "IdentityFile=/home/andi/.ssh/andi"
          "IdentitiesOnly=yes"
        ];
      };
    };
}
