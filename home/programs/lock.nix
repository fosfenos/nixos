{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib.meta) getExe;

  lockCommand = getExe pkgs.swaylock-effects;
in
{
  programs.swaylock = {
    enable = true;
    package = pkgs.swaylock-effects;

    settings = {
      image = "{config.home.homeDirectory}/pictures/wallpapers/akari.jpg";
      effect-blur = "7x5";
      effect-vignette = "0.3:0.3";
      fade-in = 0.2;

      clock = true;
      timestr = "%H:%M";
      datestr = "%A, %d de %B";

      indicator = true;
      indicator-idle-visible = false;
      indicator-radius = 120;
      indicator-thickness = 10;

      color = "1d2021";
      inside-color = "1d2021cc";
      ring-color = "504945";
      line-color = "00000000";
      text-color = "ebdbb2";

      key-hl-color = "fabd2f";
      bs-hl-color = "fb4934";

      ring-ver-color = "b8bb26";
      ring-wrong-color = "fb4934";
      ring-clear-color = "fe8019";

      show-failed-attempts = true;
    };
  };

  services.swayidle = {
    enable = true;
    package = pkgs.swayidle;

    timeouts = [
      {
        timeout = 300;
        command = lockCommand;
      }
      {
        timeout = 600;
        command = "systemctl suspend";
      }
    ];

    events = {
      before-sleep = lockCommand;
    };
  };

  programs.niri.settings.binds = {
    "super+alt+l".action.spawn = lockCommand;
  };
}
