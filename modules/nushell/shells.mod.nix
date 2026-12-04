{ config, lib, ... }:
let
  inherit (lib.attrsets) genAttrs;
  inherit (lib.meta) getExe;
  inherit (lib.trivial) const;
in
{
  flake.nixosModules.base = config.flake.nixosModules.shells;
  flake.nixosModules.shells =
    { pkgs, ... }:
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
          exec ${getExe pkgs.nushell}
        fi
      '';
    };
}
