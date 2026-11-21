{ lib, ... }:
let
  inherit (lib.attrsets) genAttrs;
  inherit (lib.lists) singleton;
  inherit (lib.trivial) const flip;
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      home.packages = singleton <| pkgs.zathura.override { useMupdf = true; };

      home.xdg.config.files."zathura/zathurarc".text = ''
        set selection-clipboard	"clipboard"
        set window-tile-basename	"true"
      '';

      home.xdg.mime-apps.default-applications = flip genAttrs (const "org.pwmt.zathura.desktop") [
        "application/pdf"
        "application/epub+zip"
        "application/x-cbz"
        "application/x-cbr"
        "application/x-cb7"
        "application/x-cbt"
      ];
    };
}
