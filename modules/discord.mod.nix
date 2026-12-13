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
          # TODO: OpenAsar disabled: its module updater unconditionally purges
          # `modules/pending`, which is read-only now that nixpkgs ships Discord's
          # modules prebuilt from the store, aborting startup before any window opens.
          # Revisit only if GooseMod/OpenAsar#251 reaches nixpkgs AND there is a
          # concrete need (nixpkgs already disables Discord's own updater).
          withOpenASAR = false;
          # TODO: re-enable once nixpkgs ships a Vencord release compatible with
          # Discord's 2026-11-06 web client (webpack patching throws
          # "i.A is not a constructor", leaving the client stuck on the splash).
          withVencord = false;
          # Chromium rejects Vulkan with --ozone-platform=wayland; force the GL path.
          commandLineArgs = "--enable-features=UseOzonePlatform --ozone-platform=wayland --disable-features=Vulkan";
        };

      xdg.mime-apps.default-applications."x-scheme-handler/discord" = "discord.desktop";
    };
}
