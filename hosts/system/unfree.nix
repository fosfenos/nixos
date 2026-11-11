{ lib, ... }:
let
  inherit (lib.lists) elem;
  inherit (lib.strings) getName;
in
{
  nixpkgs.config.allowUnfreePredicate =
    pkg:
    elem (getName pkg) [
      "steam"
      "steam-unwrapped"

      "discord"
      "discord-unwrapped"

      "dwarf-fortress"
      "phoebus"

      "rpcs3"

      "claude-code"
    ];
}
