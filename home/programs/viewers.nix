{ lib, pkgs, ... }:
let
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  xdg.mimeApps.defaultApplications =
    flip genAttrs (const "imv.desktop") [
      "image/gif"
      "image/jpeg"
      "image/png"
      "image/webp"
      "image/bmp"
      "image/tiff"
      "image/x-icon"
    ]
    // flip genAttrs (const "mupdf.desktop") [
      "application/pdf"
      "application/x-cbz"
      "application/oxps"
      "application/epub+zip"
    ];

  home.packages = [
    pkgs.imv
    pkgs.mupdf
  ];
}
