{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  flake.homeModules.desktop = config.flake.homeModules.video-player;
  flake.homeModules.video-player =
    { pkgs, ... }:
    {
      xdg.mime-apps.default-applications = flip genAttrs (const "org.kde.haruna.desktop") [
        "audio/aac"
        "audio/ac3"
        "audio/flac"
        "audio/mp4"
        "audio/mpeg"
        "audio/ogg"
        "audio/vnd.wave"
        "audio/webm"
        "audio/x-matroska"
        "audio/x-mpegurl"
        "video/mp2t"
        "video/mp4"
        "video/mpeg"
        "video/ogg"
        "video/quicktime"
        "video/vnd.avi"
        "video/webm"
        "video/x-matroska"
        "video/x-ms-wmv"
      ];

      packages = [
        pkgs.haruna

        # mpv plays URLs through yt-dlp; streamlink hands streams to it.
        pkgs.mpv
        pkgs.yt-dlp
        pkgs.streamlink
      ];
    };

  flake.nixosModules.desktop = config.flake.nixosModules.video-player;
  flake.nixosModules.video-player.programs.niri.settings.window-rules = singleton {
    # Video stays opaque when unfocused.
    matches = [
      {
        app-id = "^org\\.kde\\.haruna$";
        is-focused = false;
      }
      {
        app-id = "^mpv$";
        is-focused = false;
      }
    ];
    opacity = 1.0;
  };
}
