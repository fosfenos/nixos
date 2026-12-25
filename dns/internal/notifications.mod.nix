{ lib, node, ... }:
let
  inherit (lib.generators) toKeyValue;
  inherit (lib.lists) singleton;
in
{
  PARENT.desktop.NIXOS = node.NIXOS;
  NIXOS =
    { pkgs, ... }:
    {
      environment.systemPackages = singleton pkgs.libnotify;

      programs.niri.settings.layer-rules = singleton {
        matches = singleton { namespace = "^notifications$"; };
        block-out-from = "screencast";
      };
    };

  PARENT.desktop.HOME = node.HOME;
  HOME =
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
