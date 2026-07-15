{
  pkgs,
  ...
}:
{
  programs.niri = {
    enable = true;
    package = pkgs.niri;

    settings = {
      prefer-no-csd = true;

      hotkey-overlay.skip-at-startup = true;

      overview.workspace-shadow.enable = false;

      screenshot-path = "/home/andi/pictures/screenshots/%Y-%m-%d_%H-%M-%S.png";

      layout = {
        background-color = "transparent";

        focus-ring = {
          enable = true;

          width = 3;

          active.color = "#A8AEFF";
          inactive.color = "#505050";
        };

        gaps = 6;

        struts = {
          left = 20;
          right = 20;
          top = 20;
          bottom = 20;
        };
      };

      input = {
        keyboard.xkb = {
          layout = "br";
          variant = "abnt2";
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

        focus-follows-mouse.enable = false;
        warp-mouse-to-focus.enable = false;
      };

      cursor = {
        theme = "Adwaita";
        size = 16;

        hide-when-typing = true;
      };

      outputs."eDP-1" = {
        mode = {
          width = 1366;
          height = 768;
          refresh = 60.016;
        };

        scale = 1.0;

        position = {
          x = 0;
          y = 0;
        };
      };

      environment = {
        XDG_CURRENT_DESKTOP = "niri";
        GTK_IM_MODULE = "simple";
      };
    };
  };
}
