{
  config,
  lib,
  self,
  ...
}:
let
  inherit (lib.attrsets) attrValues;
  inherit (lib.lists) elem foldl' singleton;
  inherit (lib.trivial) flip;

  collect =
    collected: parent:
    (parent.inputs or { })
    |> attrValues
    |> flip foldl' collected (
      collected: child:
      if elem "${child}" collected then collected else collect (singleton "${child}" ++ collected) child
    );
in
{
  # Keep every flake input source in the system closure, so `nh clean`
  # never collects them and rebuilds keep working offline.
  flake.nixosModules.desktop = config.flake.nixosModules.inputs-gcroot;
  flake.nixosModules.inputs-gcroot = {
    system.extraDependencies = collect [ ] self;
  };
}
