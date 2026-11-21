{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    {
      programs.nushell.interactiveShellInit = /* nu */ ''
        alias mosh = mosh --no-init
      '';

      home.packages = singleton pkgs.mosh;

      # Control sockets.
      home.xdg.cache.files.ssh = {
        type = "directory";
        permissions = "700";
      };

      # Port and user of the machines in the DNS tree come from the system SSH
      # config (`modules/dns-hosts.mod.nix`).
      home.files.".ssh/config".text = /* sshconfig */ ''
        Host codeberg.org
          IdentitiesOnly yes
          IdentityFile ~/.ssh/sibila-git
          User git
        Host sibila sibila.home.arpa
          IdentitiesOnly yes
          IdentityFile ~/.ssh/andi
        Host *
          ControlMaster auto
          ControlPath ${config.home.xdg.cache.directory}/ssh/%r@%n:%p
          ControlPersist 60m
          ServerAliveInterval 60
          SetEnv COLORTERM="truecolor"
      '';
    };
}
