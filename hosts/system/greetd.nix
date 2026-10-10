{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.meta) getExe getExe';
  inherit (lib.modules) mkIf;
in
{
  config = mkIf config.desktop.enable {
    services.greetd = {
      enable = true;

      settings = {
        default_session = {
          user = "greeter";
          command = "${getExe pkgs.tuigreet} --time --asterisks --cmd ${getExe' config.home-manager.users.andi.programs.niri.package "niri-session"}";
        };
      };
    };
    # systemd.user.services.niri.enableDefaultPath = false;
  };
}
