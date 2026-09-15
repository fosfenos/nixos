{ config, ... }:
{
  programs.niri.settings.binds = with config.lib.niri.actions; {
    "super+return".action = spawn "ghostty";
    "super+d".action = spawn "dolphin";
    "super+b".action = spawn "helium";
    "super+a".action = spawn "pwvucontrol";

    "super+shift+o".action = toggle-overview;
    "super+shift+q".action = close-window;

    "super+h".action = focus-column-left;
    "super+j".action = focus-window-or-workspace-down;
    "super+k".action = focus-window-or-workspace-up;
    "super+l".action = focus-column-right;

    "super+shift+h".action = move-column-left;
    "super+shift+j".action = move-window-down-or-to-workspace-down;
    "super+shift+k".action = move-window-up-or-to-workspace-up;
    "super+shift+l".action = move-column-right;

    "super+home".action = focus-column-first;
    "super+end".action = focus-column-last;
    "super+shift+home".action = move-column-to-first;
    "super+shift+end".action = move-column-to-last;

    "super+r".action = switch-preset-column-width;
    "super+comma".action = consume-window-into-column;
    "super+period".action = expel-window-from-column;
    "super+shift+r".action = switch-preset-window-height;

    "super+f".action = maximize-column;
    "super+shift+f".action = fullscreen-window;
    "super+m".action = maximize-window-to-edges;
    "super+ctrl+f".action = expand-column-to-available-width;

    "super+c".action = center-column;
    "super+shift+c".action = center-visible-columns;

    "super+v".action = toggle-window-floating;
    "super+shift+v".action = switch-focus-between-floating-and-tiling;

    "super+1".action = focus-workspace 1;
    "super+2".action = focus-workspace 2;
    "super+3".action = focus-workspace 3;
    "super+4".action = focus-workspace 4;
    "super+5".action = focus-workspace 5;
    "super+6".action = focus-workspace 6;
    "super+7".action = focus-workspace 7;
    "super+8".action = focus-workspace 8;
    "super+9".action = focus-workspace 9;
    "super+0".action = focus-workspace 10;
  };
}
