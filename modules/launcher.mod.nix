{ config, lib, ... }:
let
  inherit (lib.attrsets) mapAttrs;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.launcher;
  flake.nixosModules.launcher =
    { pkgs, ... }:
    {
      programs.niri.settings.binds."super+p".action.spawn = getExe pkgs.fuzzel;
    };

  flake.homeModules.desktop = config.flake.homeModules.launcher;
  flake.homeModules.launcher =
    { osConfig, pkgs, ... }:
    let
      inherit (osConfig.theme) colors;
    in
    {
      packages = singleton pkgs.fuzzel;

      xdg.config.files."fuzzel/fuzzel.ini" = {
        generator = (pkgs.formats.ini { }).generate "fuzzel.ini";
        value = {
          main = {
            terminal = "${osConfig.environment.sessionVariables.TERMINAL} -e";
            # Spawn through niri, so apps are children of the compositor, not of the launcher.
            launch-prefix = "${getExe osConfig.programs.niri.package} msg action spawn --";
            layer = "overlay";
            icon-theme = osConfig.theme.icons.name;
            filter-desktop = true;
          };

          border.radius = osConfig.theme.cornerRadius;

          colors = mapAttrs (_: color: "${color}ff") {
            background = colors.base00;
            text = colors.base06;
            match = colors.base0A;
            selection = colors.base01;
            selection-text = colors.base06;
            selection-match = colors.base0A;
            border = colors.base09;
          };
        };
      };
    };
}
