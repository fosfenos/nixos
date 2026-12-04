{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  unfree = singleton "rpcs3";

  # Applications without configuration of their own; one that needs some moves
  # to its own file here and is imported below.
  flake.nixosModules.desktop = config.flake.nixosModules.gaming;
  flake.nixosModules.gaming.imports = [
    config.flake.nixosModules.steam
    config.flake.nixosModules.uzdoom
  ];

  flake.homeModules.desktop = config.flake.homeModules.gaming;
  flake.homeModules.gaming =
    { pkgs, ... }:
    {
      imports = [
        config.flake.homeModules.mame
        config.flake.homeModules.uzdoom
      ];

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
