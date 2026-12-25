{ config, lib, ... }:
let
  inherit (lib.dns) concatMapTree;
  inherit (lib.lists) elem;
  inherit (lib.options) mkOption mkSubmoduleOption;
  inherit (lib.strings) getName;
  inherit (lib.types) listOf str;

  allowed = config.flake.dns |> concatMapTree ({ UNFREE, ... }: UNFREE);
in
{
  options.flake.dns = mkSubmoduleOption { } {
    options.UNFREE = mkOption {
      type = listOf str;
      default = [ ];
      description = "Names of unfree packages allowed, declared by the node that uses them.";
    };
  };

  config.flake.dns.internal.unfree.NIXOS = {
    nixpkgs.config.allowUnfreePredicate = pkg: elem (getName pkg) allowed;
  };
  config.flake.dns.internal.base.NIXOS = config.flake.dns.internal.unfree.NIXOS;
}
