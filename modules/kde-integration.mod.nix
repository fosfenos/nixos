{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe';
in
{
  flake.homeModules.desktop =
    { pkgs, ... }:
    {
      packages = singleton pkgs.kdePackages.kservice;
    };

  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      # Inside the session, where XDG_DATA_DIRS includes the user profile.
      systemd.user.services.kbuildsycoca = {
        description = "Rebuild the KDE service cache";

        partOf = singleton "graphical-session.target";
        after = singleton "graphical-session.target";
        wantedBy = singleton "graphical-session.target";

        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${getExe' pkgs.kdePackages.kservice "kbuildsycoca6"} --noincremental";
        };
      };
    };
}
