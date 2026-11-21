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
  inherit (lib.strings) concatMapStrings;
in
{
  flake.nixosModules.base =
    let
      addressed = config.flake.dns.SYSTEMS |> filter ({ A, ... }: A != [ ]);

      sshServers =
        addressed
        |> filter (
          { NIXOS, SSH_HOST_KEY, ... }: SSH_HOST_KEY != null && NIXOS.config.services.openssh.enable
        );

      initrdSshServers =
        addressed
        |> filter (
          { NIXOS, INITRD_SSH_HOST_KEY, ... }:
          INITRD_SSH_HOST_KEY != null && NIXOS.config.boot.initrd.network.ssh.enable
        );

      sshPort = { NIXOS, ... }: toString <| head NIXOS.config.services.openssh.ports;

      initrdSshPort = { NIXOS, ... }: toString NIXOS.config.boot.initrd.network.ssh.port;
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
            node@{
              A,
              FQDN,
              HOSTNAME,
              SSH_HOST_KEY,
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
                  |> map (host: "[${host}]:${sshPort node}");
                publicKey = SSH_HOST_KEY;
              };
            }
          )
          |> listToAttrs
        )
        // (
          initrdSshServers
          |> map (
            node@{
              A,
              FQDN,
              HOSTNAME,
              INITRD_SSH_HOST_KEY,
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
                  |> map (host: "[${host}]:${initrdSshPort node}");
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
            node@{ FQDN, HOSTNAME, ... }:
            /* sshconfig */ ''
              Host ${last FQDN} ${HOSTNAME}
                Port ${sshPort node}
                User root
            ''
          )
        )
        + (
          initrdSshServers
          |> concatMapStrings (
            node@{ FQDN, HOSTNAME, ... }:
            /* sshconfig */ ''
              Host ${last FQDN}-initrd
                HostName ${HOSTNAME}
                Port ${initrdSshPort node}
                User root
            ''
          )
        );
    };
}
