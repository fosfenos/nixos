{ lib, node, ... }:
let
  inherit (lib.generators) mkKeyValueDefault toKeyValue;
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkDefault;
in
{
  PARENT.HOME = node.HOME;
  HOME =
    { config, pkgs, ... }:
    let
      mameConfig = "${config.xdg.config.directory}/mame";
      mameData = "${config.xdg.data.directory}/mame";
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
              wrapProgram $out/bin/mame --add-flags "-inipath ${mameConfig}"
            '';
          }
        ) { };

      xdg.data.files."mame".type = "directory";

      xdg.config.files."mame/mame.ini" = {
        generator = toKeyValue { mkKeyValue = mkKeyValueDefault { } " "; };
        value = {
          homepath = mameData;
          rompath = mkDefault "${config.directory}/games/arcade";

          cfg_directory = "${mameData}/cfg";
          nvram_directory = "${mameData}/nvram";
          input_directory = "${mameData}/inp";
          state_directory = "${mameData}/sta";
          snapshot_directory = "${mameData}/snap";
          diff_directory = "${mameData}/diff";
          comment_directory = "${mameData}/comments";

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
