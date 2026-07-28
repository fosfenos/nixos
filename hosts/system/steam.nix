{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib.lists) singleton;
in
{
  programs.steam = {
    enable = true;

    gamescopeSession.enable = true;
    extraCompatPackages = singleton pkgs.proton-ge-bin;
  };

  programs.gamemode.enable = true;
}
