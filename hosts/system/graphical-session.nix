{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
in
{
  hardware.graphics = {
    enable = true;

    extraPackages = [
      pkgs.intel-media-driver
      pkgs.mesa
    ];
  };

  qt.enable = true;

  xdg.portal = {
    enable = true;

    extraPortals = [
      pkgs.kdePackages.xdg-desktop-portal-kde
      pkgs.xdg-desktop-portal-gtk
      pkgs.xdg-desktop-portal-gnome
    ];

    config = {
      common.default = singleton "kde";
      niri."org.freedesktop.impl.portal.ScreenCast" = singleton "gnome";
    };
  };

  programs.dconf.enable = true;
  services.dbus.enable = true;

  security.pam.services.swaylock = { };

  environment.sessionVariables = {
    XDG_SESSION_TYPE = "wayland";
    MOZ_ENABLE_WAYLAND = "1";
    NIXOS_OZONE_WL = "1";
    QT_QPA_PLATFORM = "wayland";
    QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
  };

  environment.systemPackages = [
    pkgs.kdePackages.qtwayland
    pkgs.xwayland-satellite
  ];
}
