{ lib, ... }:
let
  inherit (lib.cli) toCommandLine;
  inherit (lib.lists) singleton;
  inherit (lib.strings) concatLines;
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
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
