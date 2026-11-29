{ config, lib, ... }:
let
  inherit (lib.lists) elem;
  inherit (lib.options) mkOption;
  inherit (lib.strings) getName;
  inherit (lib.types) listOf str;
in
{
  options.unfree = mkOption {
    type = listOf str;
    default = [ ];
    description = "Names of unfree packages allowed, declared by the feature that uses them.";
  };

  config.flake.nixosModules.base = config.flake.nixosModules.unfree;
  config.flake.nixosModules.unfree = {
    nixpkgs.config.allowUnfreePredicate = pkg: elem (getName pkg) config.unfree;
  };
}
