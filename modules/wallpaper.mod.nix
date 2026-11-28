{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.options) mkOption;
  inherit (lib.types) str;
in
{
  flake.homeModules.desktop =
    { pkgs, ... }:
    {
      packages = singleton pkgs.swaybg;
    };

  flake.nixosModules.desktop =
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

          serviceConfig = {
            ExecStart = "${getExe pkgs.swaybg} -i ${config.wallpaper} -m fill";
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
