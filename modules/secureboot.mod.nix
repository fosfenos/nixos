{ inputs, lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.secureboot =
    { pkgs, ... }:
    {
      imports = singleton inputs.lanzaboote.nixosModules.lanzaboote;

      environment.systemPackages = singleton pkgs.sbctl;

      # A passwordless stage 1 shell would bypass the Secure Boot chain.
      boot.initrd.systemd.emergencyAccess = false;

      boot.loader.systemd-boot.enable = false;

      boot.lanzaboote = {
        enable = true;
        pkiBundle = "/var/lib/sbctl";
      };
    };
}
