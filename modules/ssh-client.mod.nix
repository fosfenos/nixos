{ lib, ... }:
let
  inherit (lib.lists) singleton;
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

      # Port and user of DNS tree hosts come from the system SSH config.
      files.".ssh/config".text = /* sshconfig */ ''
        Host codeberg.org
          IdentitiesOnly yes
          IdentityFile ~/.ssh/sibila-git
          User git
        Host sibila sibila.home.arpa sibila-initrd
          IdentitiesOnly yes
          IdentityFile ~/.ssh/andi
        Host *
          ControlMaster auto
          ControlPath ${config.xdg.cache.directory}/ssh/%r@%n:%p
          ControlPersist 60m
          ServerAliveInterval 60
          SetEnv COLORTERM="truecolor"
      '';
    };
}
