{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.options) mkOption;
  inherit (lib.types) str;
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    {
      options.wallpaper = mkOption {
        type = str;
        description = "Image shown behind every workspace.";
      };

      config = {
        home.packages = singleton pkgs.swaybg;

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
      };
    };
}
