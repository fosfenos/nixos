{ inputs, lib, ... }:
let
  inherit (lib.modules) mkAliasOptionModule;
in
{
  # $HOME of the desktop user: features write `home.*` next to their system config.
  flake.nixosModules.desktop = {
    imports = [
      inputs.hjem.nixosModules.default
      (mkAliasOptionModule [ "home" ] [ "hjem" "users" "andi" ])
    ];

    # Relink every file on activation even without the previous manifest
    # (needed once $HOME is ephemeral), and take over files Home Manager
    # linked before during the migration.
    hjem.clobberByDefault = true;
  };
}
