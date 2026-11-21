{ inputs, lib, ... }:
let
  inherit (lib.strings) toJSON;
in
{
  flake.nixosModules.desktop =
    { lib, ... }:
    let
      # TRANSITIONAL: shared with Home Manager until phase 5.
      common = import ../home/programs/web-browser/web-browser-common.nix { inherit inputs lib; };
    in
    {
      environment.etc."chromium/policies/managed/policies.json".text = toJSON common.policy;
    };
}
