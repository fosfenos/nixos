{
  self,
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.attrsets)
    attrValues
    filterAttrs
    mapAttrs
    ;
  inherit (lib.lists) head singleton;
  inherit (lib.strings) concatLines;

  hosts =
    self.nixosConfigurations
    |> filterAttrs (_: value: value.config.services.openssh.enable)
    |> mapAttrs (
      name: value:
      let
        inherit (value) config;
      in
      ''
        Host ${name}
          User root
          HostName ${name}
          Port ${toString <| head config.services.openssh.ports}
      ''
    );
in
{
  home.activation.createSSHCacheDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p ${config.xdg.cacheHome}/ssh
    chmod 700 ${config.xdg.cacheHome}/ssh
  '';

  xdg.configFile."ssh/config".text =
    concatLines
    <|
      attrValues hosts
      ++ singleton ''
        Host best
          User root
          HostName sibila
          Port 2222
      ''
      ++ singleton ''
        Host *
            SetEnv COLORTERM=truecolor TERM=xterm-256color

            ControlMaster auto
            ControlPersist 60m
            ControlPath ${config.xdg.cacheHome}/ssh/%r@%n:%p
      '';

  home.packages = singleton pkgs.mosh;

  programs.nushell.shellAliases.mosh = "mosh --no-init";
}
