{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
in
{
  home.packages = singleton pkgs.ripgrep;

  xdg.configFile."ripgrep/config".text = ''
    --line-number
    --smart-case
  '';
}
