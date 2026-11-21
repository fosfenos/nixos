{ lib, ... }:
let
  inherit (lib.generators) toINI;
  inherit (lib.gvariant) mkInt32;
  inherit (lib.lists) singleton;
in
{
  # Cursor and icon theme for GTK, Qt (through the portal) and X11 clients.
  # The GTK 3 settings are the single definition of both themes.
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    let
      gtkSettings = config.home.xdg.config.files."gtk-3.0/settings.ini".value.Settings;
      cursorTheme = gtkSettings.gtk-cursor-theme-name;
      cursorSize = gtkSettings.gtk-cursor-theme-size;

      defaultCursor =
        pkgs.writeText "index.theme"
        <| toINI { } {
          "Icon Theme" = {
            Name = "Default";
            Comment = "Default Cursor Theme";
            Inherits = cursorTheme;
          };
        };
    in
    {
      environment.sessionVariables = {
        XCURSOR_THEME = cursorTheme;
        XCURSOR_SIZE = cursorSize;

        GTK2_RC_FILES = "${config.home.directory}/.gtkrc-2.0";
      };

      home.packages = [
        pkgs.adwaita-icon-theme
        pkgs.gruvbox-plus-icons
      ];

      # CURSOR
      home.files.".icons/default/index.theme".source = defaultCursor;
      home.files.".icons/${cursorTheme}".source = "${pkgs.adwaita-icon-theme}/share/icons/${cursorTheme}";

      home.xdg.data.files."icons/default/index.theme".source = defaultCursor;
      home.xdg.data.files."icons/${cursorTheme}".source =
        "${pkgs.adwaita-icon-theme}/share/icons/${cursorTheme}";

      home.files.".Xresources".text = ''
        Xcursor.size: ${toString cursorSize}
        Xcursor.theme: ${cursorTheme}
      '';

      # GTK
      home.xdg.config.files."gtk-3.0/settings.ini" = {
        generator = toINI { };
        value.Settings = {
          gtk-cursor-theme-name = "Adwaita";
          gtk-cursor-theme-size = 16;
          gtk-icon-theme-name = "Gruvbox-Plus-Dark";
        };
      };

      home.xdg.config.files."gtk-4.0/settings.ini" = {
        generator = toINI { };
        value.Settings = gtkSettings;
      };

      home.files.".gtkrc-2.0".text = ''
        gtk-cursor-theme-name = "${gtkSettings.gtk-cursor-theme-name}"
        gtk-cursor-theme-size = ${toString gtkSettings.gtk-cursor-theme-size}
        gtk-icon-theme-name = "${gtkSettings.gtk-icon-theme-name}"
      '';

      programs.dconf.profiles.user.databases = singleton {
        settings."org/gnome/desktop/interface" = {
          cursor-size = mkInt32 cursorSize;
          cursor-theme = cursorTheme;
          icon-theme = gtkSettings.gtk-icon-theme-name;
        };
      };

      programs.niri.settings.cursor = {
        theme = cursorTheme;
        size = cursorSize;
      };
    };
}
