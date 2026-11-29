{ config, lib, ... }:
let
  inherit (lib.meta) getExe;
  inherit (lib.strings) escapeShellArgs;
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.zoxide;
  flake.nixosModules.zoxide =
    { config, pkgs, ... }:
    {
      programs.zoxide = {
        enable = true;

        flags = [
          "--cmd"
          "cd"
        ];
      };

      # nixpkgs's zoxide module has no nushell integration.
      programs.nushell.interactiveShellInit = /* nu */ ''
        source ${
          pkgs.runCommand "zoxide-nushell-config.nu" { } /* bash */ ''
            ${getExe config.programs.zoxide.package} init nushell ${escapeShellArgs config.programs.zoxide.flags} > $out
          ''
        }
      '';
    };
}
