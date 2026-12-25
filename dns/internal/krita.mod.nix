{ lib, node, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  PARENT.desktop.HOME = node.HOME;
  HOME =
    { pkgs, ... }:
    {
      packages = singleton pkgs.krita;

      xdg.mime-apps.default-applications = flip genAttrs (const "org.kde.krita.desktop") [
        "application/x-krita"
        "image/openraster"
        "application/x-krita-paintoppreset"
      ];
    };
}
