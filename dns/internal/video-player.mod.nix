{ lib, node, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  PARENT.desktop.HOME = node.HOME;
  HOME =
    { pkgs, ... }:
    {
      packages = [
        pkgs.haruna

        # mpv plays URLs through yt-dlp; streamlink hands streams to it.
        pkgs.mpv
        pkgs.yt-dlp
        pkgs.streamlink
      ];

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
    };

  PARENT.desktop.NIXOS = node.NIXOS;
  NIXOS.programs.niri.settings.window-rules = singleton {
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
