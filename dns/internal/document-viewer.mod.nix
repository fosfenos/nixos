{ lib, node, ... }:
let
  inherit (lib.attrsets) genAttrs;
  inherit (lib.lists) singleton;
  inherit (lib.trivial) const flip;
in
{
  PARENT.desktop.HOME = node.HOME;
  HOME =
    { pkgs, ... }:
    {
      packages = singleton <| pkgs.zathura.override { useMupdf = true; };

      xdg.config.files."zathura/zathurarc".text = /* conf */ ''
        set selection-clipboard	"clipboard"
        set window-title-basename	"true"
      '';

      xdg.mime-apps.default-applications = flip genAttrs (const "org.pwmt.zathura.desktop") [
        "application/pdf"
        "application/epub+zip"
        "application/x-cbz"
        "application/x-cbr"
        "application/x-cb7"
        "application/x-cbt"
      ];
    };
}
