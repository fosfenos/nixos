{ lib, pkgs, ... }:
let
  inherit (lib.meta) getExe getExe';
in
{
  services.greetd = {
    enable = true;

    settings = {
      default_session = {
        user = "greeter";
        command = "${getExe pkgs.tuigreet} --time --asterisks --cmd ${getExe' pkgs.niri "niri-session"}";
      };
    };
  };
  # systemd.user.services.niri.enableDefaultPath = false;
}
