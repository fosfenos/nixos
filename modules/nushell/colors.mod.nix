{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  flake.homeModules.cli = config.flake.homeModules.nushell-colors;
  flake.homeModules.nushell-colors =
    { pkgs, ... }:
    let
      lsColors = pkgs.runCommand "ls_colors.txt" { } /* bash */ ''
        ${getExe pkgs.vivid} generate gruvbox-dark-hard > $out
      '';
    in
    {
      packages = singleton pkgs.vivid;

      xdg.config.files."nushell/settings.nu".value = {
        ls.use_ls_colors = true;

        color_config.row_index = "light_yellow_bold";
        color_config.header = "light_yellow_bold";
      };

      # Read at shell startup, not at evaluation time (that would be IFD).
      xdg.config.files."nushell/config.nu".text = /* nu */ ''
        $env.LS_COLORS = open --raw ${lsColors} | str trim

        $env.config.color_config.bool = {||
          if $in {
            "light_green_bold"
          } else {
            "light_red_bold"
          }
        }

        $env.config.color_config.string = {||
          if $in =~ "^(#|0x)[a-fA-F0-9]+$" {
            $in | str replace "0x" "#"
          } else {
            "white"
          }
        }
      '';
    };
}
