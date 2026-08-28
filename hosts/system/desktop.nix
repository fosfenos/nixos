{ config, lib, ... }:
let
  inherit (lib.lists) optionals;
  inherit (lib.options) mkOption;
  inherit (lib.types) bool;
in
{
  options.desktop.enable = mkOption {
    type = bool;
    default = true;
    description = "Whether this host runs as a graphical desktop session.";
  };

  imports = optionals config.desktop.enable [
    ./graphical-session.nix
    ./greetd.nix
    ./audio.nix
    ./steam.nix
    ../../home/programs/web-browser/web-browser-sys.nix
  ];
}
