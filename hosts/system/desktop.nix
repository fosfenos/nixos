{ lib, ... }:
let
  inherit (lib.options) mkOption;
  inherit (lib.types) bool;
in
{
  options.desktop.enable = mkOption {
    type = bool;
    default = true;
    description = "Whether this host runs as a graphical desktop session.";
  };
}
