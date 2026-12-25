{ lib, ... }:
let
  inherit (lib.options) mkOption mkSubmoduleOption;
  inherit (lib.types) listOf str;
in
{
  options.flake.dns = mkSubmoduleOption { } {
    options.UNFREE = mkOption {
      type = listOf str;
      default = [ ];
      description = "Names of unfree packages allowed, declared by the node that uses them.";
    };
  };
}
