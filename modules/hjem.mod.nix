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
  flake.nixosModules.base = config.flake.nixosModules.hjem;
  flake.nixosModules.hjem = {
    imports = singleton inputs.hjem.nixosModules.default;

    # Relink even without the previous manifest (ephemeral $HOME).
    hjem.clobberByDefault = true;

    # `cli`: shell and terminal tools, for every user on every machine.
    hjem.users.andi.imports = singleton config.flake.homeModules.cli;
    hjem.users.root.imports = singleton config.flake.homeModules.cli;
  };

  flake.nixosModules.desktop = config.flake.nixosModules.hjem-desktop;
  flake.nixosModules.hjem-desktop = {
    # System modules read the desktop user's $HOME through `home`.
    imports = singleton (mkAliasOptionModule [ "home" ] [ "hjem" "users" "andi" ]);

    # `desktop`: graphical applications and desktop tools.
    hjem.users.andi.imports = singleton config.flake.homeModules.desktop;
  };
}
