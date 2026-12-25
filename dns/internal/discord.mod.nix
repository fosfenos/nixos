{ lib, node, ... }:
let
  inherit (lib.lists) singleton;
in
{
  UNFREE = [
    "discord"
    "discord-unwrapped"
  ];

  PARENT.desktop.HOME = node.HOME;
  HOME =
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
