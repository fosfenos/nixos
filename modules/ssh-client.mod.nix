top@{ lib, ... }:
let
  inherit (lib.attrsets) listToAttrs;
  inherit (lib.lists)
    filter
    head
    last
    optional
    optionals
    singleton
    ;
  inherit (lib.options) mkOption;
  inherit (lib.strings) concatMapStrings concatStringsSep;
  inherit (lib.types) nullOr port str;

  sshServers = top.config.flake.dns.SYSTEMS |> filter ({ SSH_PORT, ... }: SSH_PORT != null);

  initrdSshServers =
    top.config.flake.dns.SYSTEMS |> filter ({ INITRD_SSH_PORT, ... }: INITRD_SSH_PORT != null);
in
{
  dns.node =
    { config, ... }:
    let
      # Reachable: the name resolves through `/etc/hosts` and its key is known.
      reachable = key: config.NIXOS != null && config.A != [ ] && key != null;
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
            && config.NIXOS.config.services.openssh.enable
            && config.NIXOS.config.services.openssh.ports != [ ]
          then
            head config.NIXOS.config.services.openssh.ports
          else
            null;
        description = "Port of the SSH server of this machine, or null if the other machines cannot reach it.";
      };

      options.INITRD_SSH_PORT = mkOption {
        type = nullOr port;
        readOnly = true;
        default =
          if reachable config.INITRD_SSH_HOST_KEY && config.NIXOS.config.boot.initrd.network.ssh.enable then
            config.NIXOS.config.boot.initrd.network.ssh.port
          else
            null;
        description = "Port of the initrd SSH server of this machine, or null if the other machines cannot reach it.";
      };
    };

  flake.nixosModules.base = {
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
  };

  flake.nixosModules.desktop = {
    programs.nushell.interactiveShellInit = /* nu */ ''
      alias mosh = mosh --no-init
    '';
  };

  flake.homeModules.desktop =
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
          top.config.flake.dns.SYSTEMS
          |> filter ({ SSH_PORT, INITRD_SSH_PORT, ... }: SSH_PORT != null || INITRD_SSH_PORT != null)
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
}
