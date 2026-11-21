{ lib, ... }:
let
  inherit (lib.lists) head singleton;
  inherit (lib.modules) mkForce;

  keys = import ../keys.nix;
in
{
  flake.nixosModules.server =
    { config, pkgs, ... }:
    {
      environment.systemPackages = singleton pkgs.ghostty.terminfo;

      programs.mosh.enable = true;

      fileSystems."/boot".neededForBoot = true;

      services.openssh = {
        enable = true;
        ports = singleton 2222;

        hostKeys =
          config.age.identityPaths
          |> map (path: {
            type = "ed25519";
            inherit path;
          });

        settings = {
          KbdInteractiveAuthentication = false;
          PasswordAuthentication = false;

          AcceptEnv = [
            "SHELLS"
            "COLORTERM"
          ];
        };
      };

      users.users.root.openssh.authorizedKeys.keys = singleton keys.andi;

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
        port = head config.services.openssh.ports;

        hostKeys = singleton "/sysroot/boot/ssh_host_ed25519_key";
        authorizedKeys = config.users.users.root.openssh.authorizedKeys.keys;
      };

      boot.initrd.systemd.services.sshd = {
        unitConfig.RequiresMountsFor = config.boot.initrd.network.ssh.hostKeys;
        preStart = mkForce "";
      };

      boot.initrd.secrets = mkForce { };
    };
}
