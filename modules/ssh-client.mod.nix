top@{ lib, ... }:
let
  inherit (lib.lists)
    filter
    last
    optional
    optionals
    singleton
    ;
  inherit (lib.strings) concatMapStrings concatStringsSep;
in
{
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

      # Port and user of DNS tree hosts come from the system SSH config; the
      # identity is the same for every SSH server of the tree.
      files.".ssh/config".text = /* sshconfig */ ''
        Host codeberg.org
          IdentitiesOnly yes
          IdentityFile ~/.ssh/sibila-git
          User git
        ${
          # The same servers `dns-hosts` writes the system SSH config for.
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
