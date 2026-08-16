{ pkgs, ... }:
{
  home.packages = [
    # games
    pkgs.dwarf-fortress-full

    # emulators
    pkgs.mednafen
    # pkgs.pcsx2
    pkgs.dolphin-emu
    pkgs.ppsspp-qt
    pkgs.mupen64plus
    pkgs.openmsx
    pkgs.easyrpg-player
    pkgs.scummvm
    pkgs.dosbox-staging

    # compability
    pkgs.wineWow64Packages.staging
    pkgs.winetricks

    pkgs.mangohud
  ];
}
