{ lib, node, ... }:
let
  inherit (lib.lists) singleton;
in
{
  UNFREE = singleton "rpcs3";

  # Applications without configuration of their own; one that needs some moves
  # to its own file here and registers itself on `PARENT`.
  PARENT.desktop.NIXOS = node.NIXOS;
  PARENT.desktop.HOME = node.HOME;

  HOME =
    { config, pkgs, ... }:
    {

      environment.sessionVariables = {
        MEDNAFEN_HOME = "${config.xdg.data.directory}/mednafen";
        WINEPREFIX = "${config.xdg.data.directory}/wine";
      };

      packages = [
        # LAUNCHERS
        pkgs.heroic

        # WINE
        pkgs.wineWow64Packages.staging
        pkgs.winetricks

        # OVERLAYS
        pkgs.mangohud

        # MULTI-SYSTEM
        pkgs.ares
        pkgs.mednafen

        # SONY
        pkgs.pcsx2
        pkgs.rpcs3
        pkgs.ppsspp-qt

        # NINTENDO
        pkgs.dolphin-emu

        # SEGA
        pkgs.flycast

        # MICROSOFT
        pkgs.xemu

        # ENGINES
        pkgs.easyrpg-player
        pkgs.scummvm
        pkgs.dosbox-staging
      ];

      # GE-PROTON
      # Steam gets GE-Proton from programs.steam.extraCompatPackages, which
      # Heroic cannot see, so the same package is linked into Heroic's tools.
      xdg.config.files."heroic/tools/proton/GE-Proton".source = pkgs.proton-ge-bin.steamcompattool;
    };
}
