{ lib, node, ... }:
let
  inherit (lib.meta) getExe getExe';
in
{
  PARENT.desktop.NIXOS = node.NIXOS;
  NIXOS =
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
