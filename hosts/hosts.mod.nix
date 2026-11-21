# TRANSITIONAL: replaced by the DNS tree in phase 4.
{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosConfigurations = {
    antigona = inputs.nixpkgs.lib.nixosSystem {
      modules = [
        config.flake.nixosModules.base
        config.flake.nixosModules.desktop
        config.flake.nixosModules.secureboot
        config.flake.nixosModules.antigona
      ];
    };

    sibila = inputs.nixpkgs.lib.nixosSystem {
      modules = [
        config.flake.nixosModules.base
        config.flake.nixosModules.server
        config.flake.nixosModules.secureboot
        config.flake.nixosModules.sibila
      ];
    };

    antigona-iso = config.flake.nixosConfigurations.antigona.extendModules {
      modules = singleton config.flake.nixosModules.iso;
    };

    sibila-iso = config.flake.nixosConfigurations.sibila.extendModules {
      modules = singleton config.flake.nixosModules.iso;
    };
  };
}
