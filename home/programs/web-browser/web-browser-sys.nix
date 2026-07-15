{ inputs, lib, ... }:
let
  inherit (lib.strings) toJSON;
  common = import ./web-browser-common.nix { inherit inputs lib; };
in
{
  environment.etc."chromium/policies/managed/policies.json".text = toJSON common.policy;
}
