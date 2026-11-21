{ lib, ... }:
let
  inherit (lib.meta) getExe getExe';
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    {
      # TRANSITIONAL: reads niri from Home Manager until phase 5.
      services.greetd = {
        enable = true;

        settings = {
          default_session = {
            user = "greeter";
            command = "${getExe pkgs.tuigreet} --time --asterisks --cmd ${getExe' config.home-manager.users.andi.programs.niri.package "niri-session"}";
          };
        };
      };
    };
}
