{ lib, ... }:
let
  inherit (lib.meta) getExe;
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    let
      batPager = pkgs.writeShellScriptBin "bat-pager" /* bash */ ''
        exec ${getExe pkgs.bat} --plain "$@"
      '';
    in
    {
      environment.sessionVariables = {
        BAT_PAGER = "${getExe pkgs.less} --RAW-CONTROL-CHARS --quit-if-one-screen --no-init";
        MANPAGER = getExe batPager;
        PAGER = getExe batPager;
      };

      programs.nushell.interactiveShellInit = /* nu */ ''
        alias cat = ${getExe pkgs.bat}
        alias less = ${getExe pkgs.bat} --plain
      '';
    };

  flake.homeModules.cli =
    { pkgs, ... }:
    {
      packages = [
        pkgs.bat
        pkgs.less
      ];
    };
}
