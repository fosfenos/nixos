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
  # `cli`: shell and terminal tools, for every user. `desktop`: the rest.
  flake.homeModules.cli = { };
  flake.homeModules.desktop = { };

  flake.nixosModules.desktop = {
    imports = [
      inputs.hjem.nixosModules.default

      # System modules read the desktop user's $HOME through `home`.
      (mkAliasOptionModule [ "home" ] [ "hjem" "users" "andi" ])
    ];

    # Relink even without the previous manifest (ephemeral $HOME).
    hjem.clobberByDefault = true;

    hjem.users.andi.imports = [
      config.flake.homeModules.cli
      config.flake.homeModules.desktop
    ];

    hjem.users.root.imports = singleton config.flake.homeModules.cli;
  };
}
