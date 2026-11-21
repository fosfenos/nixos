{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      home.packages = [
        # LAUNCHERS
        pkgs.heroic

        # WINE
        pkgs.wineWow64Packages.staging
        pkgs.winetricks

        # OVERLAYS
        pkgs.mangohud
      ];

      # GE-PROTON
      # Steam gets GE-Proton from programs.steam.extraCompatPackages, which
      # Heroic cannot see, so the same package is linked into Heroic's tools.
      home.xdg.config.files."heroic/tools/proton/GE-Proton".source = pkgs.proton-ge-bin.steamcompattool;
    };
}
