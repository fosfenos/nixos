{ lib, node, ... }:
let
  inherit (lib.lists) singleton;
in
{
  UNFREE = [
    "steam"
    "steam-unwrapped"
  ];

  PARENT.NIXOS = node.NIXOS;
  NIXOS =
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
