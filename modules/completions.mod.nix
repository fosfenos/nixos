{ lib, ... }:
let
  inherit (lib.meta) getExe;
in
{
  # External command completions through carapace, bridging other shells' specs.
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      environment.sessionVariables.CARAPACE_BRIDGES = "inshellisense,carapace,zsh,fish,bash";

      home.packages = [
        pkgs.carapace
        pkgs.inshellisense
        pkgs.zsh
        pkgs.fish
        pkgs.bash
      ];

      programs.nushell.interactiveShellInit = /* nu */ ''
        source ${
          pkgs.runCommand "carapace.nu" { } /* bash */ ''
            ${getExe pkgs.carapace} _carapace nushell > $out
          ''
        }
      '';
    };
}
