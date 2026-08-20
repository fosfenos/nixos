{ lib, ... }:
{
  nixpkgs.config.allowUnfreePredicate =
    pkg:
    builtins.elem (lib.getName pkg) [
      "steam"
      "steam-unwrapped"

      "discord"
      "discord-unwrapped"

      "dwarf-fortress"
      "phoebus"

      "rpcs3"
    ];
}
