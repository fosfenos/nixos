{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe getExe';
in
{
  flake.homeModules.desktop = config.flake.homeModules.audio;
  flake.homeModules.audio =
    { pkgs, ... }:
    {
      packages = singleton pkgs.playerctl;
    };

  flake.nixosModules.desktop = config.flake.nixosModules.audio;
  flake.nixosModules.audio =
    { config, pkgs, ... }:
    let
      wpctl = getExe' config.services.pipewire.wireplumber.package "wpctl";
      playerctl = getExe pkgs.playerctl;
    in
    {
      users.users.andi.extraGroups = singleton "audio";

      security.rtkit.enable = true;

      services.pipewire = {
        enable = true;

        alsa.enable = true;
        alsa.support32Bit = true;

        pulse.enable = true;

        wireplumber.enable = true;
      };

      services.blueman.enable = true;

      environment.systemPackages = singleton pkgs.pwvucontrol;

      programs.niri.settings.binds = {
        "super+a".action.spawn = getExe pkgs.pwvucontrol;

        # VOLUME
        "XF86AudioRaiseVolume".action.spawn = [
          wpctl
          "set-volume"
          "@DEFAULT_AUDIO_SINK@"
          "5%+"
        ];
        "XF86AudioLowerVolume".action.spawn = [
          wpctl
          "set-volume"
          "@DEFAULT_AUDIO_SINK@"
          "5%-"
        ];
        "XF86AudioMute".action.spawn = [
          wpctl
          "set-mute"
          "@DEFAULT_AUDIO_SINK@"
          "toggle"
        ];
        "shift+XF86AudioMute".action.spawn = [
          wpctl
          "set-mute"
          "@DEFAULT_AUDIO_SOURCE@"
          "toggle"
        ];

        # MEDIA
        "XF86AudioPlay".action.spawn = [
          playerctl
          "play-pause"
        ];
        "XF86AudioPrev".action.spawn = [
          playerctl
          "previous"
        ];
        "XF86AudioNext".action.spawn = [
          playerctl
          "next"
        ];
      };
    };
}
