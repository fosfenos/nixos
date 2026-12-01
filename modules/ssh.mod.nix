top@{ lib, ... }:
let
  inherit (lib.attrsets) listToAttrs;
  inherit (lib.dns) concatMapTree;
  inherit (lib.lists)
    filter
    head
    last
    optional
    optionals
    singleton
    ;
  inherit (lib.modules) mkForce;
  inherit (lib.options) mkOption mkSubmoduleOption;
  inherit (lib.strings) concatMapStrings concatStringsSep;
  inherit (lib.types) nullOr port str;

  # Only machines get a port: both are null without `SYSTEM`.
  sshServers = top.config.flake.dns |> concatMapTree (node: optional (node.SSH_PORT != null) node);

  initrdSshServers =
    top.config.flake.dns |> concatMapTree (node: optional (node.INITRD_SSH_PORT != null) node);
in
{
  options.flake.dns = mkSubmoduleOption { } (
    { config, ... }:
    let
      # Reachable: the name resolves through `/etc/hosts` and its key is known.
      reachable = key: config.SYSTEM != null && config.A != [ ] && key != null;
    in
    {
      options.SSH_HOST_KEY = mkOption {
        type = nullOr str;
        default = null;
        description = "SSH host public key of the machine at this name.";
      };

      options.INITRD_SSH_HOST_KEY = mkOption {
        type = nullOr str;
        default = null;
        description = "SSH host public key of the initrd of the machine at this name.";
      };

      # DERIVED
      options.SSH_PORT = mkOption {
        type = nullOr port;
        readOnly = true;
        default =
          # Without `ports`, sshd listens only where `listenAddresses` says.
          if
            reachable config.SSH_HOST_KEY
            && config.SYSTEM.config.services.openssh.enable
            && config.SYSTEM.config.services.openssh.ports != [ ]
          then
            head config.SYSTEM.config.services.openssh.ports
          else
            null;
        description = "Port of the SSH server of this machine, or null if the other machines cannot reach it.";
      };

      options.INITRD_SSH_PORT = mkOption {
        type = nullOr port;
        readOnly = true;
        default =
          if reachable config.INITRD_SSH_HOST_KEY && config.SYSTEM.config.boot.initrd.network.ssh.enable then
            config.SYSTEM.config.boot.initrd.network.ssh.port
          else
            null;
        description = "Port of the initrd SSH server of this machine, or null if the other machines cannot reach it.";
      };
    }
  );

  # CLIENT, AND EVERY SERVER
  config.flake.nixosModules.base = top.config.flake.nixosModules.ssh;
  config.flake.nixosModules.ssh =
    { config, ... }:
    {
      programs.ssh.knownHosts =
        (
          sshServers
          |> map (
            {
              A,
              FQDN,
              HOSTNAME,
              SSH_HOST_KEY,
              SSH_PORT,
              ...
            }:
            {
              name = HOSTNAME;
              value = {
                hostNames =
                  [
                    HOSTNAME
                    (last FQDN)
                  ]
                  ++ A
                  |> map (host: "[${host}]:${toString SSH_PORT}");
                publicKey = SSH_HOST_KEY;
              };
            }
          )
          |> listToAttrs
        )
        // (
          initrdSshServers
          |> map (
            {
              A,
              FQDN,
              HOSTNAME,
              INITRD_SSH_HOST_KEY,
              INITRD_SSH_PORT,
              ...
            }:
            {
              name = "${HOSTNAME}-initrd";
              value = {
                hostNames =
                  [
                    HOSTNAME
                    (last FQDN)
                  ]
                  ++ A
                  |> map (host: "[${host}]:${toString INITRD_SSH_PORT}");
                publicKey = INITRD_SSH_HOST_KEY;
              };
            }
          )
          |> listToAttrs
        );

      # Port and user, for every user of every machine.
      programs.ssh.extraConfig =
        (
          sshServers
          |> concatMapStrings (
            {
              FQDN,
              HOSTNAME,
              SSH_PORT,
              ...
            }:
            /* sshconfig */ ''
              Host ${last FQDN} ${HOSTNAME}
                Port ${toString SSH_PORT}
                User root
            ''
          )
        )
        + (
          initrdSshServers
          |> concatMapStrings (
            {
              FQDN,
              HOSTNAME,
              INITRD_SSH_PORT,
              ...
            }:
            /* sshconfig */ ''
              Host ${last FQDN}-initrd
                HostName ${HOSTNAME}
                Port ${toString INITRD_SSH_PORT}
                User root
            ''
          )
        );

      # Every SSH server of this flake, whatever turns it on (`server`, a `BUILDER`):
      # keys only, and the host key is the agenix identity named by `SSH_HOST_KEY`.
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

  config.flake.nixosModules.desktop = top.config.flake.nixosModules.mosh;
  config.flake.nixosModules.mosh = {
    programs.nushell.interactiveShellInit = /* nu */ ''
      alias mosh = mosh --no-init
    '';
  };

  config.flake.homeModules.desktop = top.config.flake.homeModules.ssh;
  config.flake.homeModules.ssh =
    { config, pkgs, ... }:
    {
      packages = singleton pkgs.mosh;

      # Control sockets.
      xdg.cache.files.ssh = {
        type = "directory";
        permissions = "700";
      };

      # The identity is the same for every SSH server of the tree; port and user
      # come from the system SSH config above.
      files.".ssh/config".text = /* sshconfig */ ''
        Host codeberg.org
          IdentitiesOnly yes
          IdentityFile ~/.ssh/sibila-git
          User git
        ${
          top.config.flake.dns
          |> concatMapTree (
            { SSH_PORT, INITRD_SSH_PORT, ... }@node: optional (SSH_PORT != null || INITRD_SSH_PORT != null) node
          )
          |> concatMapStrings (
            {
              FQDN,
              HOSTNAME,
              SSH_PORT,
              INITRD_SSH_PORT,
              ...
            }:
            /* sshconfig */ ''
              Host ${
                concatStringsSep " "
                <|
                  optionals (SSH_PORT != null) [
                    (last FQDN)
                    HOSTNAME
                  ]
                  ++ optional (INITRD_SSH_PORT != null) "${last FQDN}-initrd"
              }
                IdentitiesOnly yes
                IdentityFile ~/.ssh/andi
            ''
          )
        }Host *
          ControlMaster auto
          ControlPath ${config.xdg.cache.directory}/ssh/%r@%n:%p
          ControlPersist 60m
          ServerAliveInterval 60
          SetEnv COLORTERM="truecolor"
      '';
    };

  # SERVER
  config.flake.nixosModules.server = top.config.flake.nixosModules.ssh-server;
  config.flake.nixosModules.ssh-server =
    { config, ... }:
    {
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
