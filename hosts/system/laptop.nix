{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
in
{
  services.power-profiles-daemon.enable = true;
  services.udisks2.enable = true;
  services.upower.enable = true;

  environment.systemPackages = singleton pkgs.brightnessctl;
}
