{ inputs, lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      qt.enable = true;

      xdg.portal = {
        enable = true;

        extraPortals = [
          pkgs.kdePackages.xdg-desktop-portal-kde
          pkgs.xdg-desktop-portal-gnome
        ];

        config = {
          common.default = singleton "kde";
          niri.default = singleton "kde";
          niri."org.freedesktop.impl.portal.ScreenCast" = singleton "gnome";
        };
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

      security.pam.services.swaylock = { };

      environment.sessionVariables = {
        XDG_SESSION_TYPE = "wayland";
        MOZ_ENABLE_WAYLAND = "1";
        NIXOS_OZONE_WL = "1";
        QT_QPA_PLATFORM = "wayland;xcb";
        QT_QPA_PLATFORMTHEME = "xdgdesktopportal";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        ELECTRON_OZONE_PLATFORM_HINT = "auto";
      };

      environment.systemPackages = [
        pkgs.kdePackages.qtwayland
        inputs.niri.packages.${pkgs.stdenv.hostPlatform.system}.xwayland-satellite-unstable
      ];
    };
}
