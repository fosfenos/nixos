{ config, lib, ... }:
let
  inherit (lib.attrsets) attrValues;
  inherit (lib.meta) getExe;

  scripts = pkgs: {
    region = pkgs.writeShellApplication {
      name = "screenshot-region";
      runtimeInputs = [
        pkgs.grim
        pkgs.slurp
        pkgs.wl-clipboard
      ];
      text = /* bash */ ''
        geometry="$(slurp)" || exit 0
        grim -g "$geometry" - | wl-copy
      '';
    };

    full = pkgs.writeShellApplication {
      name = "screenshot-full";
      runtimeInputs = [
        pkgs.grim
        pkgs.wl-clipboard
      ];
      text = /* bash */ ''
        grim - | wl-copy
      '';
    };

    annotate = pkgs.writeShellApplication {
      name = "screenshot-annotate";
      runtimeInputs = [
        pkgs.grim
        pkgs.slurp
        pkgs.swappy
      ];
      text = /* bash */ ''
        geometry="$(slurp)" || exit 0
        grim -g "$geometry" - | swappy --file -
      '';
    };
  };
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.screenshot;
  flake.nixosModules.screenshot =
    { config, pkgs, ... }:
    {
      # niri's own screenshot actions; swappy below saves next to them.
      programs.niri.settings.screenshot-path = "${
        config.home.xdg.config.files."user-dirs.dirs".value.XDG_PICTURES_DIR
      }/screenshots/%Y-%m-%d_%H-%M-%S.png";

      programs.niri.settings.binds = {
        "print".action.spawn = getExe (scripts pkgs).region;
        "shift+print".action.spawn = getExe (scripts pkgs).full;
        "ctrl+print".action.spawn = getExe (scripts pkgs).annotate;
      };
    };

  flake.homeModules.desktop = config.flake.homeModules.screenshot;
  flake.homeModules.screenshot =
    { config, pkgs, ... }:
    {
      packages = [
        pkgs.grim
        pkgs.slurp
        pkgs.swappy

        # RECORDING
        pkgs.obs-studio
      ]
      ++ attrValues (scripts pkgs);

      xdg.config.files."swappy/config" = {
        generator = (pkgs.formats.ini { }).generate "swappy-config";
        value.Default = {
          save_dir = "${config.xdg.config.files."user-dirs.dirs".value.XDG_PICTURES_DIR}/screenshots";
          save_filename_format = "%Y-%m-%d_%H-%M-%S.png";
          show_panel = false;
        };
      };
    };
}
