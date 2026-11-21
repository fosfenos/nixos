{ lib, ... }:
let
  inherit (lib.cli) toCommandLine;
  inherit (lib.lists) singleton;
  inherit (lib.strings) concatLines;
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    {
      # ripgrep reads a config file only from this variable.
      environment.sessionVariables.RIPGREP_CONFIG_PATH =
        config.home.xdg.config.files."ripgrep/config".target;

      home.packages = singleton pkgs.ripgrep;

      home.xdg.config.files."ripgrep/config".text =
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
