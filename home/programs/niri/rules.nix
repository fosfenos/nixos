{ ... }:
{
  programs.niri.settings = {
    window-rules = [
      {
        matches = [ { } ];

        geometry-corner-radius = {
          bottom-left = 4.0;
          bottom-right = 4.0;
          top-left = 4.0;
          top-right = 4.0;
        };

        clip-to-geometry = true;
      }

      {
        matches = [ { is-focused = false; } ];
        opacity = 0.90;
      }

      {
        matches = [
          {
            app-id = "^org\\.kde\\.haruna$";
            is-focused = false;
          }
        ];
        opacity = 1.0;
      }

      {
        matches = [ { app-id = "^org\\.keepassxc\\.KeePassXC$"; } ];
        block-out-from = "screencast";
      }
    ];

    layer-rules = [
      {
        matches = [ { namespace = "^notifications$"; } ];
        block-out-from = "screencast";
      }

      {
        matches = [ { namespace = "^wallpaper$"; } ];
        place-within-backdrop = true;
      }
    ];
  };
}
