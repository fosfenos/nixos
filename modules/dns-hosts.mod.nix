{ config, lib, ... }:
let
  inherit (lib.attrsets) listToAttrs zipAttrsWith;
  inherit (lib.lists)
    concatLists
    concatMap
    filter
    head
    last
    ;
  inherit (lib.options) mkOption;
  inherit (lib.strings) concatMapStrings;
  inherit (lib.types) nullOr port str;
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

  flake.nixosModules.base =
    let
      addressed = config.flake.dns.SYSTEMS |> filter ({ A, ... }: A != [ ]);

      sshServers = config.flake.dns.SYSTEMS |> filter ({ SSH_PORT, ... }: SSH_PORT != null);

      initrdSshServers =
        config.flake.dns.SYSTEMS |> filter ({ INITRD_SSH_PORT, ... }: INITRD_SSH_PORT != null);
    in
    {
      networking.hosts =
        addressed
        |> concatMap (
          {
            A,
            FQDN,
            HOSTNAME,
            ...
          }:
          map (address: {
            ${address} = [
              HOSTNAME
              (last FQDN)
            ];
          }) A
        )
        |> zipAttrsWith (_: concatLists);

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
}
