{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    let
      lsColors = pkgs.runCommand "ls_colors.txt" { } /* bash */ ''
        ${getExe pkgs.vivid} generate gruvbox-dark-hard > $out
      '';
    in
    {
      home.packages = singleton pkgs.vivid;

      # Read at shell startup, not at evaluation time (that would be IFD).
      programs.nushell.interactiveShellInit = /* nu */ ''
        $env.LS_COLORS = open --raw ${lsColors} | str trim
      '';
    };
}
