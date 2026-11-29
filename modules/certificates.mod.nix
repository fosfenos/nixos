{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.base = config.flake.nixosModules.certificates;
  flake.nixosModules.certificates = {
    security.pki.caCertificateBlacklist = singleton "Comodo AAA Services root";
  };
}
