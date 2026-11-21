# TRANSITIONAL: Home Manager until phase 5 (hjem). The unfree names below move
# into their feature modules as each `home/` file is migrated.
{
  inputs,
  lib,
  self,
  ...
}:
let
  inherit (lib.lists) singleton;
in
{
  unfree = [
    "discord"
    "discord-unwrapped"

    "dwarf-fortress"
    "phoebus"

    "rpcs3"

    "claude-code"
  ];

  flake.dns.arpa.home.antigona.SYSTEM = {
    imports = singleton inputs.home-manager.nixosModules.home-manager;

    home-manager.useGlobalPkgs = true;
    home-manager.useUserPackages = true;

    home-manager.extraSpecialArgs = {
      inherit self inputs;
    };

    home-manager.users.andi = import ../../home/hosts/antigona;
  };
}
