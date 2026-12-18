top@{ lib, ... }:
let
  inherit (lib.attrsets) attrNames listToAttrs nameValuePair;
  inherit (lib.lists) filter last singleton;
  inherit (lib.strings) hasPrefix removePrefix;
in
{
  # Port and host key come from the DNS tree.
  flake.dns.arpa.home.antigona.SYSTEM =
    { pkgs, ... }:
    let
      sibila = top.config.flake.dns.arpa.home.sibila;

      mkMount =
        name:
        nameValuePair "/mnt/cornucopia/${name}" {
          device = "andi@${last sibila.FQDN}:/srv/${name}";
          fsType = "sshfs";

          options = [
            "noauto"
            "_netdev"
            "x-systemd.automount"
            "x-systemd.idle-timeout=10min"
            "x-systemd.mount-timeout=15s"
            "allow_other"
            "default_permissions"
            "reconnect"
            "ServerAliveInterval=15"
            "ServerAliveCountMax=3"
            "IdentityFile=/etc/ssh/sshfs_ed25519"
            "IdentitiesOnly=yes"
          ];
        };
    in
    {
      system.fsPackages = singleton pkgs.sshfs;

      fileSystems =
        sibila.SYSTEM.config.fileSystems
        |> attrNames
        |> filter (hasPrefix "/srv/")
        |> map (removePrefix "/srv/")
        |> map mkMount
        |> listToAttrs;
    };
}
