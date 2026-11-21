inputs:
let
  inherit (inputs.nixpkgs.lib.filesystem) listFilesRecursive;
  inherit (inputs.nixpkgs.lib.lists) filter singleton;
  inherit (inputs.nixpkgs.lib.strings) hasSuffix;
in
inputs.flake-parts.lib.mkFlake { inherit inputs; } {
  systems = singleton "x86_64-linux";

  imports = listFilesRecursive ./. |> filter (hasSuffix ".mod.nix");
}
