{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.attrsets) attrValues removeAttrs;
  inherit (lib.dns) concatMapTree;
  inherit (lib.lists)
    elem
    foldl'
    optional
    singleton
    ;
  inherit (lib.trivial) flip;

  collect =
    collected: parent:
    (parent.inputs or { })
    |> attrValues
    |> flip foldl' collected (
      collected: child:
      if elem "${child}" collected then collected else collect (singleton "${child}" ++ collected) child
    );
  sources =
    config.flake.dns |> concatMapTree ({ SOURCE, ... }: optional (SOURCE != null) "${SOURCE}");
in
{
  # Keep every flake input and DNS source in the system closure, so `nh clean`
  # never collects them and rebuilds keep working offline.
  flake.nixosModules.desktop = config.flake.nixosModules.inputs-gcroot;
  flake.nixosModules.inputs-gcroot = {
    system.extraDependencies =
      collect [ ] { inputs = removeAttrs inputs <| singleton "self"; } ++ sources;
  };
}
