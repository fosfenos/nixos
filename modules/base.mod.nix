{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.base = {
    programs.nano.enable = false;

    security.pki.caCertificateBlacklist = singleton "Comodo AAA Services root";
  };
}
