{ pkgs, ... }:
{
  home.packages = [
    pkgs.mednafen
    pkgs.pcsx2
    pkgs.mame
    pkgs.dolphin-emu
    pkgs.ppsspp-qt
    pkgs.mupen64plus
    pkgs.openmsx
    pkgs.easyrpg-player
  ];
}
