{ lib, pkgs, ... }:
let
  inherit (lib.meta) getExe;
  inherit (lib.lists) singleton;

  lsColors = pkgs.runCommand "ls_colors.txt" { } ''
    ${getExe pkgs.vivid} generate gruvbox-dark-hard > $out
  '';
in
{
  home.packages = singleton pkgs.vivid;

  # Read at shell startup, not at evaluation time (that would be IFD).
  programs.nushell.extraConfig = /* nu */ ''
    $env.LS_COLORS = open --raw ${lsColors} | str trim
  '';
}
