{
  config,
  lib,
  node,
  ...
}:
let
  inherit (lib.dns) concatMapTree;
  inherit (lib.lists) elem;
  inherit (lib.strings) getName;

  allowed = config.flake.dns |> concatMapTree ({ UNFREE, ... }: UNFREE);
in
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS = {
    nixpkgs.config.allowUnfreePredicate = pkg: elem (getName pkg) allowed;
  };
}
