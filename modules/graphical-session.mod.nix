{ config, lib, ... }:
let
  inherit (lib.attrsets) mapAttrsToList;
  inherit (lib.lists) singleton;
  inherit (lib.strings) optionalString;
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.graphical-session;
  flake.nixosModules.graphical-session =
    { config, pkgs, ... }:
    {
      environment.sessionVariables = {
        XDG_SESSION_TYPE = "wayland";
        MOZ_ENABLE_WAYLAND = "1";
        NIXOS_OZONE_WL = "1";
        QT_QPA_PLATFORM = "wayland;xcb";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        ELECTRON_OZONE_PLATFORM_HINT = "auto";
      };

      environment.systemPackages = singleton pkgs.kdePackages.qtwayland;

      xdg.portal = {
        enable = true;

        config.common.default = singleton "gtk";
      };

      # `xdg.portal` does not wire restart triggers into the user unit, so
      # switching portal backends leaves the running daemon on the old config.
      systemd.user.services.xdg-desktop-portal = {
        overrideStrategy = "asDropin";
        enableDefaultPath = false;
        restartTriggers =
          (
            config.xdg.portal.config
            |> mapAttrsToList (
              desktop: _:
              config.environment.etc."xdg/xdg-desktop-portal/${
                optionalString (desktop != "common") "${desktop}-"
              }portals.conf".source
            )
          )
          ++ config.xdg.portal.extraPortals;
      };

      programs.dconf.enable = true;
      services.dbus.enable = true;

      # DRM and backlight devices.
      users.users.andi.extraGroups = singleton "video";
    };
}
