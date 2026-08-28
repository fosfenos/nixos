{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
in
{
  programs.nano.enable = false;

  imports = [
    ./persist.nix
    ./secrets.nix
    ./locale.nix
    ./fonts.nix
    ./linux-boot.nix
    ./linux-kernel.nix
    ./desktop.nix
    ./users.nix
    ./documentation.nix
    ./ssh-server.nix
    ./shells.nix
    ./sudo.nix
    ./nix.nix
    ./keyboard.nix
    ./network
    ./bat.nix
    ./env.nix
    ./unfree.nix
    ./nuke-default-packages.nix
  ];

  environment.systemPackages = singleton pkgs.libnotify;
}
