{ lib, ... }:
let
  inherit (lib.lists) singleton filter;
  inherit (lib.modules) mkForce;
  inherit (lib.strings) concatStringsSep;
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

      # Stage 1 networkd leaves its static address on the interface at switch-root
      # (flushBeforeStage2 has no effect with the systemd initrd). NetworkManager would
      # adopt it as an unmanaged "external" connection, without DHCP or gateway: make it
      # activate the declared wired profile instead.
      networking.networkmanager.settings.device-initrd = {
        match-device = "type:ethernet";
        keep-configuration = "no";
      };

      services.chrony = {
        enable = true;
        extraConfig = "makestep 1 3";
      };

      boot.initrd.network.ssh = {
        enable = true;
        # Own port: the initrd has its own host key, kept apart in known_hosts.
        port = 2223;

        hostKeys = singleton "/esp/ssh_host_ed25519_key";
        # Straight to the passphrase prompt: in stage 1 this key unlocks the disk and nothing else.
        authorizedKeys =
          config.users.users.root.openssh.authorizedKeys.keys
          |> map (key: ''restrict,pty,command="systemd-tty-ask-password-agent --watch" ${key}'');
      };

      # The host key is read from the ESP at boot instead of being copied
      # into the initrd: drop nixpkgs's copy step and its initrd secret.
      boot.initrd.systemd.services.sshd = {
        unitConfig.RequiresMountsFor = config.boot.initrd.network.ssh.hostKeys;
        preStart = mkForce "";
      };

      # /sysroot/boot only exists once root is unlocked, which this key is for: mount the
      # ESP on its own. Same options as /boot, since both mounts share one superblock.
      boot.initrd.systemd.mounts = singleton {
        what = config.fileSystems."/boot".device;
        where = "/esp";
        type = config.fileSystems."/boot".fsType;
        options =
          config.fileSystems."/boot".options
          |> filter (option: option != "x-initrd.mount")
          |> concatStringsSep ",";
      };

      boot.initrd.secrets = mkForce { };
    };
}
