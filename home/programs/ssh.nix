{
  self,
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.hm.dag) entryAfter;
  inherit (lib.lists) head singleton;
in
{
  programs.nushell.shellAliases.mosh = "mosh --no-init";

  home.packages = singleton pkgs.mosh;

  home.activation.createSSHCacheDir = entryAfter [ "writeBoundary" ] /* bash */ ''
    mkdir -p ${config.xdg.cacheHome}/ssh
    chmod 700 ${config.xdg.cacheHome}/ssh
  '';

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings = {
      "*" = {
        ServerAliveInterval = 60;
        SetEnv.COLORTERM = "truecolor";

        ControlMaster = "auto";
        ControlPersist = "60m";
        ControlPath = "${config.xdg.cacheHome}/ssh/%r@%n:%p";
      };

      "codeberg.org" = {
        User = "git";
        IdentityFile = "~/.ssh/sibila-git";
        IdentitiesOnly = true;
      };

      "sibila" = {
        Port = toString <| head self.nixosConfigurations.sibila.config.services.openssh.ports;
        User = "root";
        IdentityFile = "~/.ssh/andi";
        IdentitiesOnly = true;
      };
    };
  };
}
