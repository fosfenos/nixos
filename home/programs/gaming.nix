{ pkgs, ... }:
{
  home.packages = [
    # games
    pkgs.dwarf-fortress-full

    # emulators
    pkgs.ares

    pkgs.mednafen
    pkgs.pcsx2
    pkgs.rpcs3
    pkgs.xemu
    pkgs.dolphin-emu
    pkgs.ppsspp-qt
    pkgs.flycast
    pkgs.easyrpg-player
    pkgs.scummvm
    pkgs.dosbox-staging

    # compability
    pkgs.wineWow64Packages.staging
    pkgs.winetricks

    pkgs.mangohud
  ];
}
