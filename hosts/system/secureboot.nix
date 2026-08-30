{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  inherit (lib.modules) mkIf mkForce;
  inherit (lib.options) mkEnableOption;
  inherit (lib.lists) singleton;

  cfg = config.secureboot;
in
{
  options.secureboot.enable = mkEnableOption "lanzaboote Secure Boot";

  imports = singleton inputs.lanzaboote.nixosModules.lanzaboote;

  config = mkIf cfg.enable {
    environment.systemPackages = singleton pkgs.sbctl;

    boot.loader.systemd-boot.enable = mkForce false;

    boot.lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
    };
  };
}
