{ config, lib, ... }:
let
  inherit (lib.meta) getExe getExe';
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.greetd;
  flake.nixosModules.greetd =
    { config, pkgs, ... }:
    {
      services.greetd = {
        enable = true;

        settings = {
          default_session = {
            user = "greeter";
            command = "${getExe pkgs.tuigreet} --time --asterisks --cmd ${getExe' config.programs.niri.package "niri-session"}";
          };
        };
      };
    };
}
