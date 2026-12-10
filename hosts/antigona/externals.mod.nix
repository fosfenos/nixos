top@{ lib, ... }:
let
  inherit (lib.attrsets) listToAttrs nameValuePair;
  inherit (lib.lists) last singleton;
in
{
  # Port and host key come from the DNS tree.
  flake.dns.arpa.home.antigona.SYSTEM =
    { config, pkgs, ... }:
    let
      mkMount =
        name:
        nameValuePair "/mnt/cornucopia/${name}" {
          device = "andi@${last top.config.flake.dns.arpa.home.sibila.FQDN}:/srv/${name}";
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
    in
    {
      system.fsPackages = singleton pkgs.sshfs;

      fileSystems =
        [
          "external0"
          "external1"
        ]
        |> map mkMount
        |> listToAttrs;
    };
}
