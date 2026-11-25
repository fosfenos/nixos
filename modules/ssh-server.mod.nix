{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkForce;
in
{
  # Every SSH server of this flake, whatever turns it on (`server`, a `BUILDER`):
  # keys only, and the host key is the agenix identity named by `SSH_HOST_KEY`.
  flake.nixosModules.base =
    { config, ... }:
    {
      services.openssh.hostKeys =
        config.age.identityPaths
        |> map (path: {
          type = "ed25519";
          inherit path;
        });

      services.openssh.settings = {
        KbdInteractiveAuthentication = false;
        PasswordAuthentication = false;
      };
    };

  flake.nixosModules.server =
    { config, pkgs, ... }:
    {
      environment.systemPackages = singleton pkgs.ghostty.terminfo;

      programs.mosh.enable = true;

      fileSystems."/boot".neededForBoot = true;

      services.openssh = {
        enable = true;
        ports = singleton 2222;

        settings = {
          AcceptEnv = [
            "SHELLS"
            "COLORTERM"
          ];
        };
      };

      users.users.root.openssh.authorizedKeys.keys = singleton (import ../entities.nix).people.andi;

      # A passwordless stage 1 shell would bypass the Secure Boot chain.
      boot.initrd.systemd.emergencyAccess = false;

      boot.initrd.systemd.network = {
        enable = true;
        networks."10-wired" = {
          matchConfig.Type = "ether";
          networkConfig.DHCP = "yes";
        };
      };

      services.chrony = {
        enable = true;
        extraConfig = "makestep 1 3";
      };

      boot.initrd.network.ssh = {
        enable = true;
        # Own port: the initrd has its own host key, kept apart in known_hosts.
        port = 2223;

        hostKeys = singleton "/sysroot/boot/ssh_host_ed25519_key";
        authorizedKeys = config.users.users.root.openssh.authorizedKeys.keys;
      };

      # The host key is read from /sysroot/boot at boot instead of being copied
      # into the initrd: drop nixpkgs's copy step and its initrd secret.
      boot.initrd.systemd.services.sshd = {
        unitConfig.RequiresMountsFor = config.boot.initrd.network.ssh.hostKeys;
        preStart = mkForce "";
      };

      boot.initrd.secrets = mkForce { };
    };
}
