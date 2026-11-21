{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe';
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      home.packages = singleton pkgs.kdePackages.kservice;

      # KDE applications outside Plasma (Dolphin's "Open with") read the
      # service cache; rebuild it inside the session, where XDG_DATA_DIRS
      # includes the user profile.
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
