{ lib, pkgs, ... }:
let
  inherit (lib.meta) getExe;
  inherit (lib.trivial) const;
  inherit (lib.attrsets) genAttrs;
in
{
  users.users.andi.shell = pkgs.nushell;
  environment.sessionVariables.SHELLS = "${getExe pkgs.nushell}:${getExe pkgs.bash}";

  environment.shells = map getExe [
    pkgs.nushell
    pkgs.bash
  ];

  environment.shellAliases = genAttrs [ "ls" "ll" "l" ] (const null);

  programs.bash.interactiveShellInit = /* bash */ ''
    if ! [ "$TERM" = "dumb" ] && [ -z "$BASH_EXECUTION_STRING" ]; then
      exec nu
    fi
  '';
}
