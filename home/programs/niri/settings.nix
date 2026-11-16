{
  lib,
  inputs,
  pkgs,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  programs.niri = {
    enable = true;
    package = inputs.niri.packages.${pkgs.stdenv.hostPlatform.system}.niri-unstable;

    settings = {
      prefer-no-csd = true;
      hotkey-overlay.skip-at-startup = true;
      overview.workspace-shadow.enable = false;

      gestures.hot-corners = {
        top-left = false;
        top-right = false;
        bottom-left = false;
        bottom-right = false;
      };

      screenshot-path = "/home/andi/cornucopia/pictures/screenshots/%Y-%m-%d_%H-%M-%S.png";

      layout = {
        background-color = "transparent";
        focus-ring.enable = false;

        preset-column-widths = [
          { proportion = 0.5; }
        ];

        default-column-width = {
          proportion = 0.5;
        };
      };

      input = {
        keyboard.xkb = {
          layout = "us";
          variant = "intl";
        };

        touchpad = {
          click-method = "button-areas";
          dwt = true;
          dwtp = true;
          natural-scroll = true;
          scroll-method = "two-finger";
          tap = true;
          tap-button-map = "left-right-middle";
          middle-emulation = true;
          accel-profile = "adaptive";
        };
      };

      cursor = {
        theme = "Adwaita";
        size = 16;

        hide-when-typing = true;
      };

      environment = {
        XDG_CURRENT_DESKTOP = "niri";
        GTK_IM_MODULE = "simple";
      };

      spawn-at-startup = singleton {
        argv = singleton <| getExe pkgs.keepassxc;
      };
    };
  };
}
