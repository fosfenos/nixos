{ config, lib, ... }:
let
  inherit (lib.generators) toKeyValue;
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.notifications;
  flake.nixosModules.notifications =
    { pkgs, ... }:
    {
      environment.systemPackages = singleton pkgs.libnotify;

      programs.niri.settings.layer-rules = singleton {
        matches = singleton { namespace = "^notifications$"; };
        block-out-from = "screencast";
      };
    };

  flake.homeModules.desktop = config.flake.homeModules.notifications;
  flake.homeModules.notifications =
    { osConfig, pkgs, ... }:
    {
      # D-Bus activated from the package's service file.
      packages = singleton pkgs.mako;

      xdg.config.files."mako/config" = {
        generator = toKeyValue { };
        value = {
          layer = "overlay";
          anchor = "top-right";

          width = 320;
          padding = "10";
          border-size = osConfig.theme.borderWidth;
          border-radius = osConfig.theme.cornerRadius;

          default-timeout = 5000;

          # A light card on purpose, apart from the dark palette.
          background-color = "#F2EDE8";
          text-color = "#302B2B";
          border-color = "#B8AAA2";
        };
      };
    };
}
