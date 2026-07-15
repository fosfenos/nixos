{
  lib,
  pkgs,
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
        layer = "overlay";
      };

      border.radius = 4;

      colors = {
        background = "1d2021ee";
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
