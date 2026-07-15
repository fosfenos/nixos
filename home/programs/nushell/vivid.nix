{ lib, pkgs, ... }:
let
  inherit (lib.meta) getExe;
  inherit (lib.strings) readFile;
  inherit (lib.lists) singleton;

  lsColors = pkgs.runCommand "ls_colors.txt" { } ''
    ${getExe pkgs.vivid} generate gruvbox-dark-hard > $out
  '';
in
{
  home.packages = singleton pkgs.vivid;

  home.sessionVariables.LS_COLORS = readFile lsColors;
}
