{ pkgs, ... }:
{
  home.packages = [
    # emulators
    pkgs.mednafen
    pkgs.pcsx2
    pkgs.mame
    pkgs.dolphin-emu
    pkgs.ppsspp-qt
    pkgs.mupen64plus
    pkgs.openmsx
    pkgs.easyrpg-player
    pkgs.scummvm
    pkgs.dosbox-staging

    pkgs.wineWow64Packages.staging
    pkgs.winetricks

    pkgs.mangohud
  ];
}
