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
        # OpenAsar disabled: its module updater unconditionally purges
        # `modules/pending`, which is read-only now that nixpkgs ships Discord's
        # modules prebuilt from the store, aborting startup before any window opens.
        # Revisit only if GooseMod/OpenAsar#251 reaches nixpkgs AND there is a
        # concrete need (nixpkgs already disables Discord's own updater).
        # withOpenASAR = true;
        withVencord = true;
        # Chromium rejects Vulkan with --ozone-platform=wayland; force the GL path
        commandLineArgs = "--disable-features=Vulkan";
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
