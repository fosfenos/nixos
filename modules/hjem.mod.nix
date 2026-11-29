{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkAliasOptionModule;
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.hjem;
  flake.nixosModules.hjem = {
    imports = [
      inputs.hjem.nixosModules.default

      # System modules read the desktop user's $HOME through `home`.
      (mkAliasOptionModule [ "home" ] [ "hjem" "users" "andi" ])
    ];

    # Relink even without the previous manifest (ephemeral $HOME).
    hjem.clobberByDefault = true;

    # `cli`: shell and terminal tools, for every user. `desktop`: the rest.
    hjem.users.andi.imports = [
      config.flake.homeModules.cli
      config.flake.homeModules.desktop
    ];

    hjem.users.root.imports = singleton config.flake.homeModules.cli;
  };
}
