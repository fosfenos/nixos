{ lib, pkgs, ... }:
let
  inherit (lib.meta) getExe;
in
{
  environment.sessionVariables = {
    EDITOR = getExe pkgs.helix;
    VISUAL = getExe pkgs.helix;
    BROWSER = "helium";
    TERMINAL = getExe pkgs.ghostty;
  };
}
