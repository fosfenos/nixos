{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  flake.homeModules.desktop = config.flake.homeModules.krita;
  flake.homeModules.krita =
    { pkgs, ... }:
    {
      xdg.mime-apps.default-applications = flip genAttrs (const "org.kde.krita.desktop") [
        "application/x-krita"
        "image/openraster"
        "application/x-krita-paintoppreset"
      ];

      packages = singleton pkgs.krita;
    };
}
