inputs:
let
  inherit (inputs.nixpkgs.lib.filesystem) listFilesRecursive;
  inherit (inputs.nixpkgs.lib.fixedPoints) composeManyExtensions;
  inherit (inputs.nixpkgs.lib.lists) filter partition singleton;
  inherit (inputs.nixpkgs.lib.path) append hasPrefix;
  inherit (inputs.nixpkgs.lib.strings) hasSuffix;

  lib =
    listFilesRecursive ./lib
    |> map import
    |> composeManyExtensions
    |> inputs.nixpkgs.lib.extend;

  dnsRoot = append ./. "dns";

  files = listFilesRecursive ./. |> filter (hasSuffix ".mod.nix") |> partition (hasPrefix dnsRoot);
in
inputs.flake-parts.lib.mkFlake
  {
    inherit inputs;
    specialArgs = { inherit lib; };
  }
  {
    systems = singleton "x86_64-linux";

    imports =
      files.wrong ++ map (file: lib.dns.mount (lib.dns.parsePath dnsRoot file) file) files.right;
  }
