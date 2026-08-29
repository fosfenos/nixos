{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkIf;
in
{
  config = mkIf config.desktop.enable {
    programs.steam = {
      enable = true;

      gamescopeSession.enable = true;
      extraCompatPackages = singleton pkgs.proton-ge-bin;
    };

    programs.gamemode.enable = true;
  };
}
