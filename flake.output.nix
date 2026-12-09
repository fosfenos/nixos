toplevelInputs:
let
  inherit (toplevelInputs.nixpkgs.lib.attrsets) attrNames getAttrs unionOfDisjoint;
  inherit (toplevelInputs.nixpkgs.lib.filesystem) listFilesRecursive;
  inherit (toplevelInputs.nixpkgs.lib.fixedPoints) composeManyExtensions;
  inherit (toplevelInputs.nixpkgs.lib.flakes) flakeRefToString;
  inherit (toplevelInputs.nixpkgs.lib.lists) filter foldl' singleton;
  inherit (toplevelInputs.nixpkgs.lib.strings)
    hasSuffix
    removePrefix
    removeSuffix
    unsafeDiscardStringContext
    ;
  inherit (toplevelInputs.nixpkgs.lib.trivial) const id importJSON;
  inherit (builtins) getFlake;

  inputs =
    listFilesRecursive ./.
    |> map toString
    |> filter (hasSuffix "/flake.nix")
    |> map (removeSuffix "/flake.nix")
    |> map (
      workspace:
      let
        lock = importJSON "${workspace}/flake.lock";
        value =
          {
            type = "path";
            inherit (toplevelInputs.self) narHash;

            path = "${toplevelInputs.self}";
            dir = removePrefix "${toplevelInputs.self}" workspace |> removePrefix "/";
          }
          |> flakeRefToString
          |> unsafeDiscardStringContext
          |> getFlake;
      in
      value.inputs
      # Avoids infinite recursion, as our output depends on `inputs`.
      |> (if workspace == toString ./. then const toplevelInputs else id)
      # Defer forcing sub-flakes until a specific input attribute is accessed.
      |> getAttrs (attrNames lock.nodes.${lock.root}.inputs or { })
    )
    |> foldl' unionOfDisjoint {
      inherit (toplevelInputs) self;
    };

  lib =
    listFilesRecursive ./lib
    |> map import
    |> composeManyExtensions
    |> inputs.nixpkgs.lib.extend;
in
inputs.flake-parts.lib.mkFlake
  {
    inherit inputs;
    specialArgs = { inherit lib; };
  }
  {
    systems = singleton "x86_64-linux";

    imports = listFilesRecursive ./. |> filter (hasSuffix ".mod.nix");
  }
