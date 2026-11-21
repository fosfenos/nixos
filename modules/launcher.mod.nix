{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    {
      home.packages = singleton pkgs.fuzzel;

      home.xdg.config.files."fuzzel/fuzzel.ini" = {
        generator = (pkgs.formats.ini { }).generate "fuzzel.ini";
        value = {
          main = {
            terminal = getExe pkgs.ghostty;
            # Spawn through niri, so apps are children of the compositor, not of the launcher.
            launch-prefix = "${getExe config.programs.niri.package} msg action spawn --";
            layer = "overlay";
          };

          border.radius = 4;

          colors = {
            background = "1d2021ff";
            text = "ebdbb2ff";
            match = "fabd2fff";
            selection = "3c3836ff";
            selection-text = "ebdbb2ff";
            selection-match = "fabd2fff";
            border = "fe8019ff";
          };
        };
      };

      programs.niri.settings.binds."super+p".action.spawn = getExe pkgs.fuzzel;
    };
}
