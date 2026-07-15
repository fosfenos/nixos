{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  xdg.mimeApps.defaultApplications = flip genAttrs (const "org.kde.krita.desktop") [
    "application/x-krita"
    "image/openraster"
    "application/x-krita-paintoppreset"
  ];

  home.packages = singleton pkgs.krita;
}
