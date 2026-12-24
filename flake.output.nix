inputs:
let
  inherit (inputs.nixpkgs.lib.filesystem) listFilesRecursive;
  inherit (inputs.nixpkgs.lib.fixedPoints) composeManyExtensions;
  inherit (inputs.nixpkgs.lib.lists) filter singleton;
  inherit (inputs.nixpkgs.lib.strings) hasSuffix;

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
