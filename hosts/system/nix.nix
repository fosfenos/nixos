{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
in
{
  persist.mountpoints = singleton "/nix";

  environment.systemPackages = [
    pkgs.nh
    pkgs.nix-index
    pkgs.nix-output-monitor
  ];

  nix.settings.experimental-features = [
    "cgroups"
    "flakes"
    "nix-command"
    "pipe-operators"
  ];

  system.disableInstallerTools = true;

  nix.channel.enable = false;

  nix.gc = {
    automatic = true;
    dates = "weekly";
    persistent = true;
    options = "--delete-older-than 3d";
  };

  nix.optimise.automatic = true;

  nix.package = pkgs.nixVersions.latest;
}
