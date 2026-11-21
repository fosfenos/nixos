{ lib, ... }:
let
  inherit (lib.generators) toINI;
  inherit (lib.gvariant) mkInt32;
  inherit (lib.lists) singleton;
in
{
  # The GTK 3 settings are the single definition of both themes.
  flake.homeModules.desktop =
    { config, pkgs, ... }:
    let
      gtkSettings = config.xdg.config.files."gtk-3.0/settings.ini".value.Settings;
      cursorTheme = gtkSettings.gtk-cursor-theme-name;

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
      packages = [
        pkgs.adwaita-icon-theme
        pkgs.gruvbox-plus-icons
      ];

      # CURSOR
      files.".icons/default/index.theme".source = defaultCursor;
      files.".icons/${cursorTheme}".source = "${pkgs.adwaita-icon-theme}/share/icons/${cursorTheme}";

      xdg.data.files."icons/default/index.theme".source = defaultCursor;
      xdg.data.files."icons/${cursorTheme}".source =
        "${pkgs.adwaita-icon-theme}/share/icons/${cursorTheme}";

      files.".Xresources".text = ''
        Xcursor.size: ${toString gtkSettings.gtk-cursor-theme-size}
        Xcursor.theme: ${cursorTheme}
      '';

      # GTK
      xdg.config.files."gtk-3.0/settings.ini" = {
        generator = toINI { };
        value.Settings = {
          gtk-cursor-theme-name = "Adwaita";
          gtk-cursor-theme-size = 16;
          gtk-icon-theme-name = "Gruvbox-Plus-Dark";
        };
      };

      xdg.config.files."gtk-4.0/settings.ini" = {
        generator = toINI { };
        value.Settings = gtkSettings;
      };

      files.".gtkrc-2.0".text = ''
        gtk-cursor-theme-name = "${gtkSettings.gtk-cursor-theme-name}"
        gtk-cursor-theme-size = ${toString gtkSettings.gtk-cursor-theme-size}
        gtk-icon-theme-name = "${gtkSettings.gtk-icon-theme-name}"
      '';
    };

  flake.nixosModules.desktop =
    { config, ... }:
    let
      gtkSettings = config.home.xdg.config.files."gtk-3.0/settings.ini".value.Settings;
    in
    {
      environment.sessionVariables = {
        XCURSOR_THEME = gtkSettings.gtk-cursor-theme-name;
        XCURSOR_SIZE = gtkSettings.gtk-cursor-theme-size;

        GTK2_RC_FILES = "${config.home.directory}/.gtkrc-2.0";
      };

      programs.dconf.profiles.user.databases = singleton {
        settings."org/gnome/desktop/interface" = {
          cursor-size = mkInt32 gtkSettings.gtk-cursor-theme-size;
          cursor-theme = gtkSettings.gtk-cursor-theme-name;
          icon-theme = gtkSettings.gtk-icon-theme-name;
        };
      };

      programs.niri.settings.cursor = {
        theme = gtkSettings.gtk-cursor-theme-name;
        size = gtkSettings.gtk-cursor-theme-size;
      };
    };
}
