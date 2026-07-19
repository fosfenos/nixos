{ ... }:
{
  imports = [
    ../home.nix
    ../programs/lock.nix
  ];

  programs.niri.settings = {
    layout.gaps = 6;
    layout.struts = {
      left = 20;
      right = 20;
      top = 20;
      bottom = 20;
    };

    outputs."eDP-1" = {
      mode = {
        width = 1366;
        height = 768;
        refresh = 60.016;
      };
      scale = 1.0;
      position = {
        x = 0;
        y = 0;
      };
    };
  };
}
