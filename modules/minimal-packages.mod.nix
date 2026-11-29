{ config, ... }:
{
  flake.nixosModules.base = config.flake.nixosModules.minimal-packages;
  flake.nixosModules.minimal-packages = {
    environment.defaultPackages = [ ];
    environment.stub-ld.enable = false;

    programs.nano.enable = false;
  };
}
