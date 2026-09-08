{ lib, pkgs, ... }:
let
  inherit (lib.cli) toCommandLine;
  inherit (lib.strings) concatLines;

  ripgrepConfig = {
    line-number = true;
    smart-case = true;
  };
in
{
  home.packages = [ pkgs.ripgrep ];

  xdg.configFile."ripgrep/config".text =
    ripgrepConfig
    |> toCommandLine (name: {
      option = "--${name}";
      sep = null;
      explicitBool = false;
    })
    |> concatLines;
}
