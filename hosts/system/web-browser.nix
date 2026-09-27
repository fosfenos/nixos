{
  inputs,
  lib,
  config,
  ...
}:
let
  inherit (lib.modules) mkIf;
  inherit (lib.strings) toJSON;
  common = import ../../home/programs/web-browser/web-browser-common.nix { inherit inputs lib; };
in
{
  config = mkIf config.desktop.enable {
    environment.etc."chromium/policies/managed/policies.json".text = toJSON common.policy;
  };
}
