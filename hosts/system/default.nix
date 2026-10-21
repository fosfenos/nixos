{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkIf;
in
{
  programs.nano.enable = false;

  imports = [
    ./secureboot.nix
    ./desktop.nix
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
    ./web-browser.nix
    ./unfree.nix
    ./steam.nix
    ./nuke-default-packages.nix
  ];

  environment.systemPackages = mkIf config.desktop.enable <| singleton pkgs.libnotify;

  # PKI
  # eMudhra intermediate CA compromise (2026-10-20).
  # Remove once nixpkgs cacert is built from NSS >= 3.131.1.
  security.pki.caCertificateBlacklist = [
    "Comodo AAA Services root"
    "emSign ECC Root CA - G3"
  ];
}
