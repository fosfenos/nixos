{ config, lib, ... }:
let
  inherit (lib.generators) toINI;
  inherit (lib.gvariant) mkInt32;
  inherit (lib.lists) singleton;
in
{
  flake.homeModules.desktop = config.flake.homeModules.cursor-icons;
  # Cursor, icon theme, and dark preference for GTK and X11 clients.
  flake.homeModules.cursor-icons =
    { osConfig, pkgs, ... }:
    let
      inherit (osConfig.theme) cursor icons;

      defaultCursor =
        pkgs.writeText "index.theme"
        <| toINI { } {
          "Icon Theme" = {
            Name = "Default";
            Comment = "Default Cursor Theme";
            Inherits = cursor.name;
          };
        };

      gtkSettings = {
        gtk-application-prefer-dark-theme = true;
        gtk-cursor-theme-name = cursor.name;
        gtk-cursor-theme-size = cursor.size;
        gtk-icon-theme-name = icons.name;
      };
    in
    {
      packages = [
        cursor.package
        icons.package
      ];

      # CURSOR
      files.".icons/default/index.theme".source = defaultCursor;
      files.".icons/${cursor.name}".source = "${cursor.package}/share/icons/${cursor.name}";

      xdg.data.files."icons/default/index.theme".source = defaultCursor;
      xdg.data.files."icons/${cursor.name}".source = "${cursor.package}/share/icons/${cursor.name}";

      files.".Xresources".text = /* xresources */ ''
        Xcursor.size: ${toString cursor.size}
        Xcursor.theme: ${cursor.name}
      '';

      # GTK
      xdg.config.files."gtk-3.0/settings.ini" = {
        generator = toINI { };
        value.Settings = gtkSettings;
      };

      xdg.config.files."gtk-4.0/settings.ini" = {
        generator = toINI { };
        value.Settings = gtkSettings;
      };

      files.".gtkrc-2.0".text = /* gtkrc */ ''
        gtk-cursor-theme-name = "${cursor.name}"
        gtk-cursor-theme-size = ${toString cursor.size}
        gtk-icon-theme-name = "${icons.name}"
      '';
    };

  flake.nixosModules.desktop = config.flake.nixosModules.cursor-icons;
  flake.nixosModules.cursor-icons =
    { config, ... }:
    let
      inherit (config.theme) cursor icons;
    in
    {
      environment.sessionVariables = {
        XCURSOR_THEME = cursor.name;
        XCURSOR_SIZE = cursor.size;

        GTK2_RC_FILES = "$HOME/.gtkrc-2.0";
      };

      programs.dconf.profiles.user.databases = singleton {
        settings."org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
          cursor-size = mkInt32 cursor.size;
          cursor-theme = cursor.name;
          icon-theme = icons.name;
        };
      };

      programs.niri.settings.cursor = {
        theme = cursor.name;
        inherit (cursor) size;
      };
    };
}
