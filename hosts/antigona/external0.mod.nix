{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  # sibila's external disk over SSH. Address, port and host key come from the
  # DNS tree (`modules/dns-hosts.mod.nix`).
  flake.dns.arpa.home.antigona.SYSTEM =
    { pkgs, ... }:
    {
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
          "IdentityFile=/home/andi/.ssh/andi"
          "IdentitiesOnly=yes"
        ];
      };
    };
}
