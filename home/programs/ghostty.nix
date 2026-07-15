{ pkgs, ... }:
{
  xdg.configFile."xdg-terminals.list".text = ''
    com.mitchellh.ghostty.desktop
  '';

  programs.ghostty = {
    enable = true;
    package = pkgs.ghostty;

    settings = {
      theme = "Gruvbox Dark Hard";

      font-family = "JetBrainsMono Nerd Font";
      font-size = 14;

      window-padding-x = 8;
      window-padding-y = 8;

      scrollback-limit = 100 * 1024 * 1024; # 100MiB

      mouse-hide-while-typing = true;

      confirm-close-surface = false;
      quit-after-last-window-closed = true;

      window-decoration = false;

      keybind = [
        "ctrl+shift+c=copy_to_clipboard"
        "ctrl+shift+v=paste_from_clipboard"

        "ctrl+shift+enter=reset_font_size"
        "ctrl+shift+plus=increase_font_size:1"
        "ctrl+shift+minus=decrease_font_size:1"
      ];
    };
  };
}
