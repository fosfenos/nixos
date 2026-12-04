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
      inherit (config.theme) colors;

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
      # Every Qt app reads its palette and style from kdeglobals.
      qt = {
        enable = true;
        platformTheme = "kde";
        style = "breeze";
      };

      # System-wide default. KConfig cascades it under the user's writable
      # ~/.config/kdeglobals, which apps keep writing their own settings to.
      environment.etc."xdg/kdeglobals".text = toINI { } {
        General.ColorScheme = "Gruvbox";

        "Colors:Window" = colorGroup colors.base00 colors.base01;
        "Colors:View" = colorGroup colors.base00 colors.base01;
        "Colors:Button" = colorGroup colors.base01 colors.base02;
        "Colors:Header" = colorGroup colors.base01 colors.base00;
        "Colors:Tooltip" = colorGroup colors.base01 colors.base00;
        "Colors:Complementary" = colorGroup colors.base00 colors.base01;
        "Colors:Selection" = colorGroup colors.base02 colors.base03;
      };

      # Inside the session, where XDG_DATA_DIRS includes the user profile.
      systemd.user.services.kbuildsycoca = {
        description = "Rebuild the KDE service cache";

        partOf = singleton "graphical-session.target";
        after = singleton "graphical-session.target";
        wantedBy = singleton "graphical-session.target";

        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${getExe' pkgs.kdePackages.kservice "kbuildsycoca6"} --noincremental";
        };
      };
    };
}
