{ inputs, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.modules) mkForce;
  inherit (lib.options) mkOption;
in
{
  flake.nixosModules.desktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      # Typed with niri-flake's settings schema; other features add binds,
      # outputs and startup programs here.
      options.programs.niri.settings = mkOption {
        type = inputs.niri.lib.settings.make-type { inherit lib pkgs; };
        default = { };
        description = "niri configuration, rendered to KDL and checked with `niri validate` at build time.";
      };

      config = {
        # Package and session from nixpkgs; niri-flake provides the build.
        programs.niri.enable = true;
        programs.niri.package = inputs.niri.packages.${pkgs.stdenv.hostPlatform.system}.niri-unstable;
        programs.niri.useNautilus = false;

        # No text-to-speech user here: drop the speech daemon and its voices
        # that `services.graphical-desktop` enables by default.
        services.speechd.enable = false;

        # Window-manager-only sessions would otherwise run XDG autostart
        # entries; startup programs are declared in `spawn-at-startup`.
        services.xserver.desktopManager.runXdgAutostartIfNone = false;

        # The nixpkgs module replaces the portal choice for niri; keep KDE as
        # default and GNOME only for screencasting.
        xdg.portal.config.niri = mkForce {
          default = singleton "kde";
          "org.freedesktop.impl.portal.ScreenCast" = singleton "gnome";
        };

        home.xdg.config.files."niri/config.kdl".source = config.programs.niri.settings.validated {
          inherit (config.programs.niri) package;
        };

        home.packages = singleton pkgs.playerctl;

        programs.niri.settings = {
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

            preset-column-widths = singleton { proportion = 0.5; };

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

          # Theme and size come from `modules/appearance.mod.nix`.
          cursor.hide-when-typing = true;

          environment = {
            XDG_CURRENT_DESKTOP = "niri";
            GTK_IM_MODULE = "simple";
          };

          # RULES
          window-rules = [
            {
              matches = singleton { };

              geometry-corner-radius = {
                bottom-left = 4.0;
                bottom-right = 4.0;
                top-left = 4.0;
                top-right = 4.0;
              };

              clip-to-geometry = true;
            }

            {
              matches = singleton { is-focused = false; };
              opacity = 0.90;
            }

            {
              matches = singleton {
                app-id = "^org\\.kde\\.haruna$";
                is-focused = false;
              };
              opacity = 1.0;
            }

            {
              matches = singleton { app-id = "^org\\.keepassxc\\.KeePassXC$"; };
              block-out-from = "screencast";
            }
          ];

          layer-rules = [
            {
              matches = singleton { namespace = "^notifications$"; };
              block-out-from = "screencast";
            }

            {
              matches = singleton { namespace = "^wallpaper$"; };
              place-within-backdrop = true;
            }
          ];

          # KEYBINDS
          binds = {
            "super+return".action.spawn = singleton "ghostty";
            "super+d".action.spawn = singleton "dolphin";
            "super+b".action.spawn = singleton "helium";
            "super+a".action.spawn = singleton "pwvucontrol";

            "super+shift+o".action.toggle-overview = [ ];
            "super+shift+q".action.close-window = [ ];

            "super+h".action.focus-column-left = [ ];
            "super+j".action.focus-window-or-workspace-down = [ ];
            "super+k".action.focus-window-or-workspace-up = [ ];
            "super+l".action.focus-column-right = [ ];

            "super+shift+h".action.move-column-left = [ ];
            "super+shift+j".action.move-window-down-or-to-workspace-down = [ ];
            "super+shift+k".action.move-window-up-or-to-workspace-up = [ ];
            "super+shift+l".action.move-column-right = [ ];

            "super+home".action.focus-column-first = [ ];
            "super+end".action.focus-column-last = [ ];
            "super+shift+home".action.move-column-to-first = [ ];
            "super+shift+end".action.move-column-to-last = [ ];

            "super+r".action.switch-preset-column-width = [ ];
            "super+comma".action.consume-window-into-column = [ ];
            "super+period".action.expel-window-from-column = [ ];
            "super+shift+r".action.switch-preset-window-height = [ ];

            "super+f".action.maximize-column = [ ];
            "super+shift+f".action.fullscreen-window = [ ];
            "super+m".action.maximize-window-to-edges = [ ];
            "super+ctrl+f".action.expand-column-to-available-width = [ ];

            "super+c".action.center-column = [ ];
            "super+shift+c".action.center-visible-columns = [ ];

            "super+v".action.toggle-window-floating = [ ];
            "super+shift+v".action.switch-focus-between-floating-and-tiling = [ ];

            "super+1".action.focus-workspace = singleton 1;
            "super+2".action.focus-workspace = singleton 2;
            "super+3".action.focus-workspace = singleton 3;
            "super+4".action.focus-workspace = singleton 4;
            "super+5".action.focus-workspace = singleton 5;
            "super+6".action.focus-workspace = singleton 6;
            "super+7".action.focus-workspace = singleton 7;
            "super+8".action.focus-workspace = singleton 8;
            "super+9".action.focus-workspace = singleton 9;
            "super+0".action.focus-workspace = singleton 10;

            # HARDWARE
            "XF86AudioRaiseVolume".action.spawn = [
              "wpctl"
              "set-volume"
              "@DEFAULT_AUDIO_SINK@"
              "5%+"
            ];
            "XF86AudioLowerVolume".action.spawn = [
              "wpctl"
              "set-volume"
              "@DEFAULT_AUDIO_SINK@"
              "5%-"
            ];
            "XF86AudioMute".action.spawn = [
              "wpctl"
              "set-mute"
              "@DEFAULT_AUDIO_SINK@"
              "toggle"
            ];
            "shift+XF86AudioMute".action.spawn = [
              "wpctl"
              "set-mute"
              "@DEFAULT_AUDIO_SOURCE@"
              "toggle"
            ];

            "XF86MonBrightnessUp".action.spawn = [
              (getExe pkgs.brightnessctl)
              "set"
              "5%+"
            ];
            "XF86MonBrightnessDown".action.spawn = [
              (getExe pkgs.brightnessctl)
              "set"
              "5%-"
            ];

            "XF86AudioPlay".action.spawn = [
              (getExe pkgs.playerctl)
              "play-pause"
            ];
            "XF86AudioPrev".action.spawn = [
              (getExe pkgs.playerctl)
              "previous"
            ];
            "XF86AudioNext".action.spawn = [
              (getExe pkgs.playerctl)
              "next"
            ];
          };
        };
      };
    };
}
