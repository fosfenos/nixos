{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  home.packages = singleton pkgs.playerctl;

  programs.niri.settings.binds = {
    # Audio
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

    # Brightness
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

    # Media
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
}
