{ config, lib, ... }:
let
  inherit (lib.generators) toKeyValue;
  inherit (lib.lists) singleton;
in
{
  flake.homeModules.desktop = config.flake.homeModules.btop;
  flake.homeModules.btop =
    { osConfig, pkgs, ... }:
    let
      inherit (osConfig.theme) colors;
      color_theme = "base16";
    in
    {
      packages = singleton pkgs.btop;

      xdg.data.files."applications/btop.desktop".text = /* ini */ ''
        [Desktop Entry]
        Hidden=true
      '';

      xdg.config.files."btop/themes/${color_theme}.theme".text = /* ini */ ''
        theme[main_bg]="#${colors.base00}"
        theme[main_fg]="#${colors.base05}"
        theme[title]="#${colors.base06}"
        theme[hi_fg]="#${colors.base0D}"
        theme[selected_bg]="#${colors.base02}"
        theme[selected_fg]="#${colors.base07}"
        theme[inactive_fg]="#${colors.base03}"
        theme[graph_text]="#${colors.base05}"
        theme[meter_bg]="#${colors.base01}"
        theme[proc_misc]="#${colors.base0C}"
        theme[cpu_box]="#${colors.base03}"
        theme[mem_box]="#${colors.base03}"
        theme[net_box]="#${colors.base03}"
        theme[proc_box]="#${colors.base03}"
        theme[div_line]="#${colors.base02}"
        theme[temp_start]="#${colors.base0B}"
        theme[temp_mid]="#${colors.base0A}"
        theme[temp_end]="#${colors.base08}"
        theme[cpu_start]="#${colors.base0B}"
        theme[cpu_mid]="#${colors.base0A}"
        theme[cpu_end]="#${colors.base08}"
        theme[free_start]="#${colors.base0B}"
        theme[free_mid]="#${colors.base0C}"
        theme[free_end]="#${colors.base0D}"
        theme[cached_start]="#${colors.base0D}"
        theme[cached_mid]="#${colors.base0C}"
        theme[cached_end]="#${colors.base0B}"
        theme[available_start]="#${colors.base0A}"
        theme[available_mid]="#${colors.base09}"
        theme[available_end]="#${colors.base08}"
        theme[used_start]="#${colors.base09}"
        theme[used_mid]="#${colors.base08}"
        theme[used_end]="#${colors.base0F}"
        theme[download_start]="#${colors.base0D}"
        theme[download_mid]="#${colors.base0C}"
        theme[download_end]="#${colors.base0B}"
        theme[upload_start]="#${colors.base0E}"
        theme[upload_mid]="#${colors.base09}"
        theme[upload_end]="#${colors.base08}"
        theme[process_start]="#${colors.base0B}"
        theme[process_mid]="#${colors.base0A}"
        theme[process_end]="#${colors.base08}"
      '';

      xdg.config.files."btop/btop.conf" = {
        generator = toKeyValue { };
        value = {
          inherit color_theme;
          rounded_corners = osConfig.theme.cornerRadius > 0;
        };
      };
    };
}
