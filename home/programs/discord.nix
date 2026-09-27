{ lib, pkgs, ... }:
let
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  xdg.mimeApps.defaultApplications = flip genAttrs (const "discord.desktop") [
    "x-scheme-handler/discord"
  ];

  home.packages = [
    (
      (pkgs.discord.override {
        withOpenASAR = true;
        withVencord = true;
      }).overrideAttrs
        (old: {
          nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.makeWrapper ];

          postFixup = /* bash */ ''
            wrapProgram $out/opt/Discord/Discord \
              --set ELECTRON_OZONE_PLATFORM_HINT "auto" \
              --add-flags "--enable-features=UseOzonePlatform --ozone-platform=wayland"
          '';
        })
    )
  ];
}
