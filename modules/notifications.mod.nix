{ lib, ... }:
let
  inherit (lib.generators) toKeyValue;
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      environment.systemPackages = singleton pkgs.libnotify;
    };

  flake.homeModules.desktop =
    { pkgs, ... }:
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
          border-size = 2;
          border-radius = 4;

          default-timeout = 5000;

          background-color = "#F2EDE8";
          text-color = "#302B2B";
          border-color = "#B8AAA2";
        };
      };
    };
}
