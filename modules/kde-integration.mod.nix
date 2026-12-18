{ config, lib, ... }:
let
  inherit (lib.generators) toINI;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe';
  inherit (lib.strings) concatMapStringsSep substring;
  inherit (lib.trivial) fromHexString;
in
{
  flake.homeModules.desktop = config.flake.homeModules.kde-integration;
  flake.homeModules.kde-integration =
    { pkgs, ... }:
    {
      packages = singleton pkgs.kdePackages.kservice;
    };

  flake.nixosModules.desktop = config.flake.nixosModules.kde-integration;
  flake.nixosModules.kde-integration =
    { config, pkgs, ... }:
    let
      inherit (config.theme) colors font;

      # "rrggbb" -> "r,g,b", the format KConfig colors use.
      rgb =
        hex:
        concatMapStringsSep "," (index: toString <| fromHexString <| substring index 2 hex) [
          0
          2
          4
        ];

      colorGroup = background: alternate: {
        BackgroundNormal = rgb background;
        BackgroundAlternate = rgb alternate;
        ForegroundNormal = rgb colors.base05;
        ForegroundInactive = rgb colors.base04;
        ForegroundActive = rgb colors.base0A;
        ForegroundLink = rgb colors.base0D;
        ForegroundVisited = rgb colors.base0E;
        ForegroundNegative = rgb colors.base08;
        ForegroundNeutral = rgb colors.base09;
        ForegroundPositive = rgb colors.base0B;
        DecorationFocus = rgb colors.base0D;
        DecorationHover = rgb colors.base0C;
      };
    in
    {
      environment.sessionVariables = {
        QT_QPA_PLATFORMTHEME = "kde";
        QT_STYLE_OVERRIDE = "breeze";
      };

      environment.systemPackages = [
        pkgs.kdePackages.breeze
        pkgs.kdePackages.kio
        pkgs.kdePackages.plasma-integration
      ];

      # System-wide default. KConfig cascades it under the user's writable
      # ~/.config/kdeglobals, which apps keep writing their own settings to.
      environment.etc."xdg/kdeglobals".text = toINI { } {
        General = {
          ColorScheme = "Gruvbox";
          font = "${font.sans.name},10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
          fixed = "${font.mono.name},${toString font.mono.size},-1,5,400,0,0,0,0,0,0,0,0,0,0,1";
        };
        Icons.Theme = config.theme.icons.name;

        "Colors:Window" = colorGroup colors.base00 colors.base01;
        "Colors:View" = colorGroup colors.base00 colors.base01;
        "Colors:Button" = colorGroup colors.base01 colors.base02;
        "Colors:Header" = colorGroup colors.base01 colors.base00;
        "Colors:Tooltip" = colorGroup colors.base01 colors.base00;
        "Colors:Complementary" = colorGroup colors.base00 colors.base01;
        "Colors:Selection" = colorGroup colors.base02 colors.base03;
      };

      # Minimal XDG menu so `kbuildsycoca6` indexes `.desktop` entries for
      # Dolphin's "Open With" dialog without pulling `plasma-workspace`.
      environment.etc."xdg/menus/applications.menu".text = /* xml */ ''
        <!DOCTYPE Menu PUBLIC "-//freedesktop//DTD Menu 1.0//EN"
         "http://www.freedesktop.org/standards/menu-spec/1.0/menu.dtd">
        <Menu>
          <Name>Applications</Name>
          <DefaultAppDirs/>
          <DefaultDirectoryDirs/>
          <Include>
            <All/>
          </Include>
        </Menu>
      '';

      # Sets QT_PLUGIN_PATH, QML2_IMPORT_PATH, and /share/color-schemes without
      # pulling `kdePackages.systemsettings` or `kdePackages.breeze.qt5`.
      qt.enable = true;

      # Inside the session, where XDG_DATA_DIRS includes the user profile.
      systemd.user.services.kbuildsycoca = {
        description = "Rebuild the KDE service cache";

        partOf = singleton "graphical-session.target";
        after = singleton "graphical-session.target";
        wantedBy = singleton "graphical-session.target";

        restartTriggers = [
          config.environment.etc."xdg/kdeglobals".source
          config.environment.etc."xdg/menus/applications.menu".source
        ];

        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${getExe' pkgs.kdePackages.kservice "kbuildsycoca6"} --noincremental";
        };
      };
    };
}
