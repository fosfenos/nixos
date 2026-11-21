{ lib, ... }:
let
  inherit (lib.attrsets) attrNames filterAttrs genAttrs;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.trivial) const flip;
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    {
      home.packages = [
        pkgs.imv

        (pkgs.makeDesktopItem {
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
          # Every type imv is the default for.
          mimeTypes =
            config.home.xdg.mime-apps.default-applications
            |> filterAttrs (_: applications: applications == singleton "imv.desktop")
            |> attrNames;
          noDisplay = false;
        })
      ];

      home.xdg.mime-apps.default-applications = flip genAttrs (const "imv.desktop") [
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
