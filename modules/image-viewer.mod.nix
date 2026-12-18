{ config, lib, ... }:
let
  inherit (lib.attrsets) attrNames filterAttrs genAttrs;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.trivial) const flip;
in
{
  flake.homeModules.desktop = config.flake.homeModules.image-viewer;
  flake.homeModules.image-viewer =
    { config, pkgs, ... }:
    let
      imvDesktop = pkgs.makeDesktopItem {
        name = "imv";
        desktopName = "imv";
        genericName = "Image viewer";
        comment = "Fast freeimage-based Image Viewer";
        exec = "${getExe pkgs.imv} %F";
        terminal = false;
        categories = [
          "Graphics"
          "2DGraphics"
          "Viewer"
        ];
        mimeTypes =
          config.xdg.mime-apps.default-applications
          |> filterAttrs (_: applications: applications == singleton "imv.desktop")
          |> attrNames;
        noDisplay = false;
      };
    in
    {
      packages = singleton pkgs.imv;

      xdg.data.files."applications/imv.desktop".source = "${imvDesktop}/share/applications/imv.desktop";

      xdg.mime-apps.default-applications = flip genAttrs (const "imv.desktop") [
        "image/gif"
        "image/jpeg"
        "image/png"
        "image/webp"
        "image/bmp"
        "image/tiff"
        "image/x-icon"
      ];
    };
}
