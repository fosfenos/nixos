{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
  inherit (lib.meta) getExe;
in
{
  home.packages = singleton pkgs.imv;

  xdg.mimeApps.defaultApplications = flip genAttrs (const "imv.desktop") [
    "image/gif"
    "image/jpeg"
    "image/png"
    "image/webp"
    "image/bmp"
    "image/tiff"
    "image/x-icon"
  ];

  xdg.desktopEntries.imv = {
    name = "imv";
    genericName = "Image viewer";
    comment = "Fast freeimage-based Image Viewer";
    exec = "${getExe pkgs.imv} %F";
    terminal = false;
    categories = [
      "Graphics"
      "2DGraphics"
      "Viewer"
    ];
    mimeType = [
      "image/bmp"
      "image/gif"
      "image/jpeg"
      "image/png"
      "image/tiff"
      "image/webp"
      "image/x-icon"
    ];
    noDisplay = false;
  };
}
