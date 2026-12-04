{ config, lib, ... }:
let
  inherit (lib.generators) mkKeyValueDefault;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.ghostty;
  flake.nixosModules.ghostty =
    { pkgs, ... }:
    {
      environment.sessionVariables.TERMINAL = getExe pkgs.ghostty;

      programs.niri.settings.binds."super+return".action.spawn = getExe pkgs.ghostty;
    };

  flake.nixosModules.server = config.flake.nixosModules.ghostty-terminfo;
  # Machines reached over SSH from Ghostty.
  flake.nixosModules.ghostty-terminfo =
    { pkgs, ... }:
    {
      environment.systemPackages = singleton pkgs.ghostty.terminfo;
    };

  flake.homeModules.cli = config.flake.homeModules.ghostty-nushell;
  # Replaces Ghostty's nushell module, dropping its ssh and sudo wrappers.
  flake.homeModules.ghostty-nushell.xdg.data.files."nushell/vendor/autoload/ssh.nu".text = /* nu */ ''
    export module ghostty { }
  '';

  flake.homeModules.desktop = config.flake.homeModules.ghostty;
  flake.homeModules.ghostty =
    { osConfig, pkgs, ... }:
    {
      packages = singleton pkgs.ghostty;

      xdg.config.files."xdg-terminals.list".text = /* text */ ''
        com.mitchellh.ghostty.desktop
      '';

      xdg.config.files."ghostty/config" = {
        generator =
          (pkgs.formats.keyValue {
            listsAsDuplicateKeys = true;
            mkKeyValue = mkKeyValueDefault { } " = ";
          }).generate
            "ghostty-config";

        value = {
          theme = "Gruvbox Dark Hard";

          font-family = osConfig.theme.font.mono.name;
          font-size = osConfig.theme.font.mono.size;

          window-padding-x = 8;
          window-padding-y = 8;

          scrollback-limit = 100 * 1024 * 1024; # 100MiB

          mouse-hide-while-typing = true;
          mouse-scroll-multiplier = "discrete:1";

          confirm-close-surface = false;
          quit-after-last-window-closed = true;

          window-decoration = false;

          keybind = [
            "ctrl+shift+c=copy_to_clipboard"
            "ctrl+shift+v=paste_from_clipboard"

            "ctrl+shift+z=jump_to_prompt:-2"
            "ctrl+shift+x=jump_to_prompt:2"

            "ctrl+shift+h=write_scrollback_file:paste"
            "ctrl+shift+i=inspector:toggle"

            "ctrl+shift+page_down=scroll_page_fractional:0.33"
            "ctrl+shift+down=scroll_page_lines:1"
            "ctrl+shift+j=scroll_page_lines:1"

            "ctrl+shift+page_up=scroll_page_fractional:-0.33"
            "ctrl+shift+up=scroll_page_lines:-1"
            "ctrl+shift+k=scroll_page_lines:-1"

            "ctrl+shift+home=scroll_to_top"
            "ctrl+shift+end=scroll_to_bottom"

            "ctrl+shift+enter=reset_font_size"
            "ctrl+shift+plus=increase_font_size:1"
            "ctrl+shift+minus=decrease_font_size:1"

            "ctrl+shift+t=new_window"
            "ctrl+shift+q=close_surface"

            "ctrl+tab=next_tab"
            "ctrl+shift+tab=previous_tab"

            "ctrl+shift+1=goto_tab:1"
            "ctrl+shift+2=goto_tab:2"
            "ctrl+shift+3=goto_tab:3"
            "ctrl+shift+4=goto_tab:4"
            "ctrl+shift+5=goto_tab:5"
            "ctrl+shift+6=goto_tab:6"
            "ctrl+shift+7=goto_tab:7"
            "ctrl+shift+8=goto_tab:8"
            "ctrl+shift+9=goto_tab:9"
            "ctrl+shift+0=goto_tab:10"
          ];
        };
      };
    };
}
