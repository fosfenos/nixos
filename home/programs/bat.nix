{ lib, pkgs, ... }:
let
  inherit (lib.meta) getExe;

  batPager = pkgs.writeScriptBin "bat-pager" /* bash */ ''
    #!${getExe pkgs.bash}

    ${getExe pkgs.bat} --plain
  '';
in
{
  home.sessionVariables = {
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
