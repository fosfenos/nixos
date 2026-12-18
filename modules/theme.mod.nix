{ config, lib, ... }:
let
  inherit (lib.options) mkOption;
  inherit (lib.types)
    attrsOf
    ints
    package
    str
    strMatching
    ;

  named = description: {
    name = mkOption {
      type = str;
      description = "Name of the ${description}.";
    };

    package = mkOption {
      type = package;
      description = "Package that provides the ${description}.";
    };
  };
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.theme;
  # The look of the desktop, read by every feature that draws something.
  flake.nixosModules.theme =
    { pkgs, ... }:
    {
      options.theme = {
        colors = mkOption {
          type = attrsOf <| strMatching "[0-9a-f]{6}";
          description = "base16 palette (`base00`…`base0F`), lowercase hex without `#`.";
        };

        cornerRadius = mkOption {
          type = ints.unsigned;
          description = "Corner radius of windows and popups, in pixels.";
        };

        borderWidth = mkOption {
          type = ints.unsigned;
          description = "Border width of windows and popups, in pixels.";
        };

        font.sans = named "sans-serif font";
        font.mono = named "monospace font" // {
          size = mkOption {
            type = ints.positive;
            description = "Default monospace font size, in points.";
          };
        };
        icons = named "icon theme";

        cursor = named "cursor theme" // {
          size = mkOption {
            type = ints.positive;
            description = "Cursor size, in pixels.";
          };
        };
      };

      config.theme = {
        # Gruvbox Dark Hard.
        colors = {
          base00 = "1d2021";
          base01 = "3c3836";
          base02 = "504945";
          base03 = "665c54";
          base04 = "bdae93";
          base05 = "d5c4a1";
          base06 = "ebdbb2";
          base07 = "fbf1c7";
          base08 = "fb4934";
          base09 = "fe8019";
          base0A = "fabd2f";
          base0B = "b8bb26";
          base0C = "8ec07c";
          base0D = "83a598";
          base0E = "d3869b";
          base0F = "d65d0e";
        };

        cornerRadius = 4;
        borderWidth = 2;

        font.sans = {
          name = "Lexend";
          package = pkgs.lexend;
        };

        font.mono = {
          name = "JetBrainsMono Nerd Font";
          package = pkgs.nerd-fonts.jetbrains-mono;
          size = 14;
        };

        icons = {
          name = "Gruvbox-Plus-Dark";
          package = pkgs.gruvbox-plus-icons;
        };

        cursor = {
          name = "breeze_cursors";
          package = pkgs.kdePackages.breeze;
          size = 16;
        };
      };
    };
}
