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
  # Name resolution and SSH client trust for every machine in the DNS tree
  # that has an address.
  flake.nixosModules.base =
    let
      addressed = config.flake.dns.SYSTEMS |> filter ({ A, ... }: A != [ ]);

      sshServers =
        addressed
        |> filter (
          { NIXOS, SSH_HOST_KEY, ... }: SSH_HOST_KEY != null && NIXOS.config.services.openssh.enable
        );

      sshPort = { NIXOS, ... }: toString <| head NIXOS.config.services.openssh.ports;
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
        |> listToAttrs;

      programs.ssh.extraConfig =
        sshServers
        |> concatMapStrings (
          node@{ FQDN, HOSTNAME, ... }:
          /* sshconfig */ ''
            Host ${last FQDN} ${HOSTNAME}
              Port ${sshPort node}
              User root
          ''
        );
    };
}
