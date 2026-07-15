{ lib, pkgs, ... }:
let
  inherit (lib.meta) getExe;
  inherit (lib.generators) toGitINI;
  inherit (lib.lists) singleton;

  difft = pkgs.writeShellScriptBin "difft" /* bash */ ''
    exec ${getExe pkgs.difftastic} --background dark "$@"
  '';
in
{
  home.packages = singleton difft;

  # GIT INTEGRATION
  xdg.configFile."git/config".text = toGitINI {
    diff.external = getExe difft;
    diff.tool = "difftastic";
    difftool.difftastic.cmd = # sh
      ''${getExe difft} "$LOCAL" "$REMOTE"'';
  };
}
