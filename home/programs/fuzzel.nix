{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib.meta) getExe;
in
{
  programs.fuzzel = {
    enable = true;
    package = pkgs.fuzzel;

    settings = {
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

  programs.niri.settings.binds = {
    "super+p".action.spawn = getExe pkgs.fuzzel;
  };
}
