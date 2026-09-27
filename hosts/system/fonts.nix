{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkIf;
in
{
  console = {
    earlySetup = true;
    font = "Lat2-Terminus16";
    packages = singleton pkgs.terminus_font;
  };

  fonts.packages = mkIf config.desktop.enable [
    pkgs.lexend
    pkgs.nerd-fonts.jetbrains-mono

    pkgs.noto-fonts
    pkgs.noto-fonts-cjk-sans
    pkgs.noto-fonts-lgc-plus
    pkgs.noto-fonts-color-emoji
  ];
}
