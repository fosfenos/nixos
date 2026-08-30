{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
in
{
  programs.nano.enable = false;

  imports = [
    ./secureboot.nix
    ./desktop.nix
    ./persist.nix
    ./secrets.nix
    ./locale.nix
    ./fonts.nix
    ./graphical-session.nix
    ./greetd.nix
    ./linux-boot.nix
    ./linux-kernel.nix
    ./users.nix
    ./audio.nix
    ./documentation.nix
    ./shells.nix
    ./sudo.nix
    ./nix.nix
    ./keyboard.nix
    ./network
    ./bat.nix
    ./env.nix
    ../../home/programs/web-browser/web-browser-sys.nix
    ./unfree.nix
    ./steam.nix
    ./nuke-default-packages.nix
  ];

  environment.systemPackages = singleton pkgs.libnotify;
}
