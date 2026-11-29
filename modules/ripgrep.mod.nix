{ config, lib, ... }:
let
  inherit (lib.cli) toCommandLine;
  inherit (lib.lists) singleton;
  inherit (lib.strings) concatLines;
in
{
  flake.homeModules.cli = config.flake.homeModules.ripgrep;
  flake.homeModules.ripgrep =
    { config, pkgs, ... }:
    {
      # ripgrep reads a config file only from this variable.
      environment.sessionVariables.RIPGREP_CONFIG_PATH = config.xdg.config.files."ripgrep/config".target;

      packages = singleton pkgs.ripgrep;

      xdg.config.files."ripgrep/config".text =
        {
          line-number = true;
          smart-case = true;
        }
        |> toCommandLine (name: {
          option = "--${name}";
          sep = null;
          explicitBool = false;
        })
        |> concatLines;
    };
}
