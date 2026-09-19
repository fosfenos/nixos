{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
in
{
  networking.hosts."192.168.100.143" = singleton "sibila";

  programs.ssh.knownHosts.sibila = {
    hostNames = singleton "[sibila]:2222";
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIF8fvBbm/N5kxztdnH7dRJCuax2PjkJJproAlbXO0yzi";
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
      "Port=2222"
      "IdentityFile=/home/andi/.ssh/andi"
      "IdentitiesOnly=yes"
    ];
  };
}
