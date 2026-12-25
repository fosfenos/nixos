{ lib, node, ... }:
let
  inherit (lib.lists) head singleton;
  inherit (lib.modules) mkDefault;
in
{
  PARENT.base.NIXOS = node.console.NIXOS;
  console.NIXOS =
    { pkgs, ... }:
    {
      console = {
        earlySetup = true;
        font = "Lat2-Terminus16";
        packages = singleton pkgs.terminus_font;
      };

      fonts.fontconfig.enable = mkDefault false;
    };

  PARENT.desktop.NIXOS = node.NIXOS;
  NIXOS =
    { config, pkgs, ... }:
    {
      fonts.fontconfig.enable = true;

      fonts.packages = [
        config.theme.font.sans.package
        config.theme.font.mono.package

        pkgs.noto-fonts
        pkgs.noto-fonts-cjk-sans
        pkgs.noto-fonts-lgc-plus
        pkgs.noto-fonts-color-emoji
      ];

      fonts.fontconfig.defaultFonts = {
        sansSerif = singleton config.theme.font.sans.name;
        monospace = singleton config.theme.font.mono.name;
      };

      programs.dconf.profiles.user.databases = singleton {
        settings."org/gnome/desktop/interface".font-name =
          "${head config.fonts.fontconfig.defaultFonts.sansSerif} 9";
      };
    };
}
