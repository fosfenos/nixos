{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.lists) head singleton;
  inherit (lib.modules) mkIf;
in
{
  console = {
    earlySetup = true;
    font = "Lat2-Terminus16";
    packages = singleton pkgs.terminus_font;
  };

  fonts.fontconfig.enable = config.desktop.enable;

  fonts.packages = mkIf config.desktop.enable [
    pkgs.lexend
    pkgs.nerd-fonts.jetbrains-mono

    pkgs.noto-fonts
    pkgs.noto-fonts-cjk-sans
    pkgs.noto-fonts-lgc-plus
    pkgs.noto-fonts-color-emoji
  ];

  fonts.fontconfig.defaultFonts.sansSerif = mkIf config.desktop.enable <| singleton "Lexend";

  programs.dconf.profiles.user.databases =
    mkIf config.desktop.enable
    <| singleton {
      settings."org/gnome/desktop/interface".font-name =
        "${head config.fonts.fontconfig.defaultFonts.sansSerif} 9";
    };
}
