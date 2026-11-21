{
  unfree = [ "rpcs3" ];

  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      home.packages = [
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
    };
}
