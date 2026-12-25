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

  modFiles = dir: listFilesRecursive dir |> filter (hasSuffix ".mod.nix");
in
inputs.flake-parts.lib.mkFlake
  {
    inherit inputs;
    specialArgs = { inherit lib; };
  }
  {
    systems = singleton "x86_64-linux";

    imports =
      modFiles ./options
      ++ (modFiles ./dns |> map (file: lib.dns.mount (lib.dns.parsePath ./dns file) file));
  }
