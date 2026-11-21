{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  unfree = [
    "steam"
    "steam-unwrapped"
  ];

  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      programs.steam = {
        enable = true;

        gamescopeSession.enable = true;
        extraCompatPackages = singleton pkgs.proton-ge-bin;
      };

      programs.gamemode.enable = true;
    };
}
