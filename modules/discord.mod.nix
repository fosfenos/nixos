{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  unfree = [
    "discord"
    "discord-unwrapped"
  ];

  flake.homeModules.desktop = config.flake.homeModules.discord;
  flake.homeModules.discord =
    { pkgs, ... }:
    {
      packages =
        singleton
        <| pkgs.discord.override {
          # `libspeechd` (`spd_open`) crashes Discord's `ThreadPoolForeg` when no
          # speech-dispatcher daemon is running, leaving recurring coredumps.
          withTTS = false;
          withVencord = true;
          withOpenASAR = true;
        };

      xdg.mime-apps.default-applications."x-scheme-handler/discord" = "discord.desktop";
    };
}
