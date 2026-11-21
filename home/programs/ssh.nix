{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.hm.dag) entryAfter;
  inherit (lib.lists) singleton;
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

      # Port and user come from the system SSH config generated from the DNS tree.
      "sibila sibila.home.arpa" = {
        IdentityFile = "~/.ssh/andi";
        IdentitiesOnly = true;
      };
    };
  };
}
