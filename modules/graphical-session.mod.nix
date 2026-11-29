{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkForce;
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.graphical-session;
  flake.nixosModules.graphical-session =
    { pkgs, ... }:
    {
      qt.enable = true;

      xdg.portal = {
        enable = true;

        extraPortals = mkForce [
          pkgs.kdePackages.xdg-desktop-portal-kde
          pkgs.xdg-desktop-portal-gnome
        ];

        # The niri entry lives in `modules/niri.mod.nix`.
        config.common.default = singleton "kde";
      };

      systemd.user.services."plasma-xdg-desktop-portal-kde" = {
        description = "Portal service (KDE implementation)";
        serviceConfig = {
          Type = "dbus";
          BusName = "org.freedesktop.impl.portal.desktop.kde";
          ExecStart = "${pkgs.kdePackages.xdg-desktop-portal-kde}/libexec/xdg-desktop-portal-kde";

          UnsetEnvironment = "QT_QPA_PLATFORMTHEME";
        };
      };

      environment.etc."xdg/menus/applications.menu".source =
        "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";

      programs.dconf.enable = true;
      services.dbus.enable = true;

      environment.sessionVariables = {
        XDG_SESSION_TYPE = "wayland";
        MOZ_ENABLE_WAYLAND = "1";
        NIXOS_OZONE_WL = "1";
        QT_QPA_PLATFORM = "wayland;xcb";
        QT_QPA_PLATFORMTHEME = "xdgdesktopportal";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        ELECTRON_OZONE_PLATFORM_HINT = "auto";
      };

      environment.systemPackages = singleton pkgs.kdePackages.qtwayland;

      # DRM and backlight devices.
      users.users.andi.extraGroups = singleton "video";
    };
}
