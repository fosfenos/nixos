{ lib, ... }:
let
  inherit (lib.meta) getExe;
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    let
      screenshot-region = pkgs.writeShellApplication {
        name = "screenshot-region";
        runtimeInputs = [
          pkgs.grim
          pkgs.slurp
          pkgs.wl-clipboard
        ];
        text = /* bash */ ''
          grim -g "$(slurp)" - | wl-copy
        '';
      };

      screenshot-full = pkgs.writeShellApplication {
        name = "screenshot-full";
        runtimeInputs = [
          pkgs.grim
          pkgs.wl-clipboard
        ];
        text = /* bash */ ''
          grim - | wl-copy
        '';
      };

      screenshot-annotate = pkgs.writeShellApplication {
        name = "screenshot-annotate";
        runtimeInputs = [
          pkgs.grim
          pkgs.slurp
          pkgs.swappy
        ];
        text = /* bash */ ''
          grim -g "$(slurp)" - | swappy -f -
        '';
      };
    in
    {
      home.packages = [
        pkgs.grim
        pkgs.slurp
        pkgs.swappy

        screenshot-region
        screenshot-full
        screenshot-annotate
      ];

      home.xdg.config.files."swappy/config" = {
        generator = (pkgs.formats.ini { }).generate "swappy-config";
        value.Default = {
          save_dir = "${config.home.xdg.config.files."user-dirs.dirs".value.XDG_PICTURES_DIR}/screenshots";
          save_filename_format = "%Y-%m-%d_%H-%M-%S.png";
          show_panel = false;
        };
      };

      programs.niri.settings.binds = {
        "print".action.spawn = getExe screenshot-region;
        "shift+print".action.spawn = getExe screenshot-full;
        "ctrl+print".action.spawn = getExe screenshot-annotate;
      };
    };
}
