{ inputs, lib, ... }:
let
  inherit (lib.modules) mkAliasOptionModule;
in
{
  flake.nixosModules.desktop = {
    imports = [
      inputs.hjem.nixosModules.default
      (mkAliasOptionModule [ "home" ] [ "hjem" "users" "andi" ])
    ];

    # Relink even without the previous manifest (ephemeral $HOME).
    hjem.clobberByDefault = true;
  };
}
