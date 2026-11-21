{ lib, ... }:
let
  inherit (lib.meta) getExe;
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      environment.sessionVariables.CARAPACE_BRIDGES = "inshellisense,carapace,zsh,fish,bash";

      programs.nushell.interactiveShellInit = /* nu */ ''
        source ${
          pkgs.runCommand "carapace.nu" { } /* bash */ ''
            ${getExe pkgs.carapace} _carapace nushell > $out
          ''
        }
      '';
    };

  flake.homeModules.cli =
    { pkgs, ... }:
    {
      packages = [
        pkgs.carapace
        pkgs.inshellisense
        pkgs.zsh
        pkgs.fish
        pkgs.bash
      ];
    };
}
