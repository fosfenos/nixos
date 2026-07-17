{ lib, pkgs, ... }:
let
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  programs.zathura = {
    enable = true;
    package = pkgs.zathura.override { useMupdf = true; };

    options = {
      selection-clipboard = "clipboard";
      window-tile-basename = true;
    };
  };

  xdg.mimeApps.defaultApplications = flip genAttrs (const "org.pwmt.zathura.desktop") [
    "application/pdf"
    "application/epub+zip"
    "application/x-cbz"
    "application/x-cbr"
    "application/x-cb7"
    "application/x-cbt"
  ];
}
