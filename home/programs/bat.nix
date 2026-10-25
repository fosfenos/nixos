{ lib, pkgs, ... }:
let
  inherit (lib.meta) getExe;

  batPager = pkgs.writeShellScriptBin "bat-pager" /* bash */ ''
    exec ${getExe pkgs.bat} --plain "$@"
  '';
in
{
  home.sessionVariables = {
    BAT_PAGER = "${getExe pkgs.less} --RAW-CONTROL-CHARS --quit-if-one-screen --no-init";
    MANPAGER = "${getExe batPager}";
    PAGER = "${getExe batPager}";
  };

  programs.nushell.shellAliases = {
    cat = getExe pkgs.bat;
    less = "${getExe pkgs.bat} --plain";
  };

  home.packages = [
    pkgs.bat
    pkgs.less
  ];
}
