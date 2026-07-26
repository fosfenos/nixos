{ lib, osConfig, ... }:
let
  inherit (lib.options) mkOption;
  inherit (lib.types) enum str;
in
{
  options.host = {
    name = mkOption {
      type = enum [
        "antigona"
        "sibila"
      ];
      default = osConfig.networking.hostName;
      description = "Current host's identity";
    };

    wallpaper = mkOption {
      type = str;
      description = "Current host's wallpaper";
    };
  };
}
