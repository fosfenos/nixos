{ lib, node, ... }:
let
  inherit (lib.lists) singleton;
in
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS = {
    security.pki.caCertificateBlacklist = singleton "Comodo AAA Services root";
  };
}
