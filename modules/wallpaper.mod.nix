{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.options) mkOption;
  inherit (lib.types) str;
in
{
  flake.homeModules.desktop = config.flake.homeModules.wallpaper;
  flake.homeModules.wallpaper =
    { pkgs, ... }:
    {
      packages = singleton pkgs.swaybg;
    };

  flake.nixosModules.desktop = config.flake.nixosModules.wallpaper;
  flake.nixosModules.wallpaper =
    { config, pkgs, ... }:
    {
      options.wallpaper = mkOption {
        type = str;
        description = "Image shown behind every workspace.";
      };

      config = {
        systemd.user.services.swaybg = {
          description = "Wallpaper daemon";

          partOf = singleton "graphical-session.target";
          after = singleton "graphical-session.target";
          requisite = singleton "graphical-session.target";
          wantedBy = singleton "niri.service";

          unitConfig.ConditionPathExists = config.wallpaper;

          serviceConfig = {
            ExecStart = "${getExe pkgs.swaybg} --image ${config.wallpaper} --mode fill";
            Restart = "on-failure";
          };
        };

        programs.niri.settings.layer-rules = singleton {
          matches = singleton { namespace = "^wallpaper$"; };
          place-within-backdrop = true;
        };
      };
    };
}
