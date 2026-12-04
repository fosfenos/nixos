top@{ lib, ... }:
let
  inherit (lib.lists) last singleton;
in
{
  # Port and host key come from the DNS tree.
  flake.dns.arpa.home.antigona.SYSTEM =
    { config, pkgs, ... }:
    {
      system.fsPackages = singleton pkgs.sshfs;

      fileSystems."/mnt/cornucopia/external0" = {
        device = "andi@${last top.config.flake.dns.arpa.home.sibila.FQDN}:/srv/external0";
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
          "IdentityFile=${config.users.users.andi.home}/.ssh/andi"
          "IdentitiesOnly=yes"
        ];
      };
    };
}
