{ lib, ... }:
let
  inherit (lib.generators) mkKeyValueDefault toKeyValue;
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkDefault;
in
{
  flake.homeModules.mame =
    { config, pkgs, ... }:
    let
      mameHome = "${config.directory}/.mame";
    in
    {
      packages =
        singleton
        <| pkgs.callPackage (
          {
            symlinkJoin,
            makeWrapper,
            mame,
          }:
          symlinkJoin {
            name = "mame";
            paths = singleton mame;
            nativeBuildInputs = singleton makeWrapper;
            postBuild = /* bash */ ''
              wrapProgram $out/bin/mame --add-flags "-inipath ${mameHome}"
            '';
          }
        ) { };

      files.".mame/mame.ini" = {
        generator = toKeyValue { mkKeyValue = mkKeyValueDefault { } " "; };
        value = {
          homepath = mameHome;
          rompath = mkDefault "${config.directory}/games/arcade";

          cfg_directory = "${mameHome}/cfg";
          nvram_directory = "${mameHome}/nvram";
          input_directory = "${mameHome}/inp";
          state_directory = "${mameHome}/sta";
          snapshot_directory = "${mameHome}/snap";
          diff_directory = "${mameHome}/diff";
          comment_directory = "${mameHome}/comments";

          video = "opengl";
          filter = 0;
          prescale = 1;
          gl_glsl = 1;
          gl_glsl_filter = 0;
          glsl_shader_mame0 = "glsl/nimitz_crt";
        };
      };
    };
}
