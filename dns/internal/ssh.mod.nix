top@{ lib, ... }:
let
  inherit (lib.attrsets)
    filterAttrs
    getAttrFromPath
    listToAttrs
    mapAttrsToList
    unionOfDisjoint
    zipAttrsWith
    ;
  inherit (lib.dns) concatMapTree;
  inherit (lib.generators) toSSHConfig;
  inherit (lib.lists)
    concatLists
    filter
    foldl'
    last
    length
    optional
    optionals
    singleton
    ;
  inherit (lib.meta) getExe';
  inherit (lib.modules) mkForce;
  inherit (lib.strings) concatMapStrings concatStringsSep;
  inherit (lib.trivial) throwIf;

  entities = import ../../entities.nix;

  # Only machines get a port: both are null without `SYSTEM`.
  sshServers = top.config.flake.dns |> concatMapTree (node: optional (node.SSH_PORT != null) node);

  initrdSshServers =
    top.config.flake.dns |> concatMapTree (node: optional (node.INITRD_SSH_PORT != null) node);

  sshForwards =
    top.config.flake.dns |> concatMapTree (node: optional (node.SSH_FORWARD != null) node);

  forwardPortCollisions =
    sshForwards
    |> map (
      { HOSTNAME, SSH_FORWARD, ... }:
      {
        ${toString SSH_FORWARD.localPort} = singleton HOSTNAME;
      }
    )
    |> zipAttrsWith (_: concatLists)
    |> filterAttrs (_: hosts: length hosts > 1);

  forwardCollisionMessage =
    forwardPortCollisions
    |> mapAttrsToList (
      localPort: hosts: "local port ${localPort} is claimed by ${concatStringsSep ", " hosts}"
    )
    |> concatStringsSep "; ";

  mkForwardHost =
    {
      FQDN,
      HOST,
      HOSTNAME,
      SSH_FORWARD,
      ...
    }:
    let
      host =
        throwIf (HOST == null) "`${HOSTNAME}` defines `SSH_FORWARD` without a `HOST`."
        <| getAttrFromPath HOST top.config.flake.dns;
    in
    throwIf (host.SSH_PORT == null)
      "`${HOSTNAME}` defines `SSH_FORWARD`, but its host `${host.HOSTNAME}` has no reachable `SSH_PORT`."
    <| {
      "${last FQDN} ${HOSTNAME}" = {
        HostName = host.HOSTNAME;
        Port = host.SSH_PORT;
        User = "andi";
        IdentitiesOnly = true;
        IdentityFile = "~/.ssh/andi.pub";
        ControlMaster = false;
        ControlPersist = false;
        LocalForward = "127.0.0.1:${toString SSH_FORWARD.localPort} ${SSH_FORWARD.address}:${toString SSH_FORWARD.port}";
        RequestTTY = false;
      };
    };

  mkKnownHost =
    {
      name,
      port,
      publicKey,
    }:
    {
      A,
      AAAA,
      FQDN,
      HOSTNAME,
      ...
    }:
    {
      inherit name;
      value = {
        hostNames =
          [
            HOSTNAME
            (last FQDN)
          ]
          ++ A
          ++ AAAA
          |> map (host: "[${host}]:${toString port}");
        inherit publicKey;
      };
    };
in
{
  # CLIENT, AND EVERY SERVER
  PARENT.base.NIXOS = top.node.NIXOS;
  NIXOS =
    { config, ... }:
    {
      programs.ssh.knownHosts = {
        "github.com".publicKey = entities.forges.github;
        "tangled.org".publicKey = entities.forges.tangled;
      }
      // (
        sshServers
        |> map (
          node:
          mkKnownHost {
            name = node.HOSTNAME;
            port = node.SSH_PORT;
            publicKey = node.SSH_HOST_KEY;
          } node
        )
        |> listToAttrs
      )
      // (
        initrdSshServers
        |> map (
          node:
          mkKnownHost {
            name = "${node.HOSTNAME}-initrd";
            port = node.INITRD_SSH_PORT;
            publicKey = node.INITRD_SSH_HOST_KEY;
          } node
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

      # Every SSH server of this flake: keys only, and the host key is the agenix
      # identity named by `SSH_HOST_KEY`.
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

  PARENT.desktop.NIXOS.imports = [
    top.node.mosh.NIXOS
    top.node.agent.NIXOS
  ];
  mosh.NIXOS =
    { pkgs, ... }:
    {
      programs.nushell.interactiveShellInit = /* nu */ ''
        alias mosh = ${getExe' pkgs.mosh "mosh"} --no-init
      '';
    };

  agent.NIXOS = {
    programs.ssh.startAgent = true;
  };

  PARENT.desktop.HOME = top.node.HOME;
  HOME =
    { config, pkgs, ... }:
    {
      packages = singleton pkgs.mosh;

      # Control sockets.
      xdg.cache.files.ssh = {
        type = "directory";
        permissions = "700";
      };

      # Expose `programs.ssh.startAgent`'s socket to systemd --user (niri, KeePassXC) and Nushell.
      xdg.config.files."environment.d/10-ssh-agent.conf".text = /* systemd */ ''
        SSH_AUTH_SOCK=''${XDG_RUNTIME_DIR}/ssh-agent
      '';

      xdg.config.files."nushell/config.nu".text = /* nu */ ''
        if ($env.SSH_AUTH_SOCK? | is-empty) and ($env.XDG_RUNTIME_DIR? | is-not-empty) {
          $env.SSH_AUTH_SOCK = ($env.XDG_RUNTIME_DIR | path join ssh-agent)
        }
      '';

      # The identity is the same for every SSH server of the tree; port and user
      # come from the system SSH config above.
      files.".ssh/config".text = /* sshconfig */ ''
        Include ${config.xdg.config.directory}/ssh/config
      '';

      xdg.config.files."ssh/config" = {
        generator = toSSHConfig;
        value.Host =
          throwIf (
            forwardPortCollisions != { }
          ) "Colliding `SSH_FORWARD` local ports: ${forwardCollisionMessage}."
          <| (
            (
              top.config.flake.dns
              |> concatMapTree (
                {
                  FQDN,
                  HOSTNAME,
                  SSH_PORT,
                  INITRD_SSH_PORT,
                  ...
                }:
                optional (SSH_PORT != null || INITRD_SSH_PORT != null) {
                  ${
                    concatStringsSep " "
                    <|
                      optionals (SSH_PORT != null) [
                        (last FQDN)
                        HOSTNAME
                      ]
                      ++ optional (INITRD_SSH_PORT != null) "${last FQDN}-initrd"
                  } =
                    {
                      IdentitiesOnly = true;
                      IdentityFile = "~/.ssh/andi.pub";
                      ControlMaster = false;
                      ControlPersist = false;
                    };
                }
              )
            )
            ++ map mkForwardHost sshForwards
            |> foldl' unionOfDisjoint {
              "github.com tangled.org" = {
                IdentitiesOnly = true;
                IdentityFile = "~/.ssh/andi-git.pub";
                User = "git";
              };

              "*" = {
                ControlMaster = "auto";
                ControlPath = "${config.xdg.cache.directory}/ssh/%r@%n:%p";
                ControlPersist = "60m";
                ServerAliveInterval = 60;
                SetEnv = ''COLORTERM="truecolor"'';
              };
            }
          );
      };
    };

  # SERVER
  PARENT.server.NIXOS = top.node.server.NIXOS;
  server.NIXOS =
    { config, ... }:
    {
      fileSystems."/boot".neededForBoot = true;

      services.openssh = {
        enable = true;
        ports = singleton 2222;

        settings = {
          AcceptEnv = [
            "SHELLS"
            "COLORTERM"
          ];
          AllowAgentForwarding = false;
          AllowTcpForwarding = "local";
          AllowUsers = [
            "root"
            "andi"
          ];
          LoginGraceTime = 30;
          MaxAuthTries = 3;
        };
      };

      users.users.root.openssh.authorizedKeys.keys = singleton entities.people.andi;

      boot.initrd.systemd.network = {
        enable = true;
        networks."10-wired" = {
          matchConfig.Type = "ether";
          networkConfig.DHCP = "yes";
          # Match NetworkManager's MAC client identifier so stage 2 renews the same DHCP lease.
          dhcpV4Config.ClientIdentifier = "mac";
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
