{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe getExe';

  clipboard-history =
    pkgs:
    pkgs.writeShellApplication {
      name = "clipboard-history";
      runtimeInputs = [
        pkgs.cliphist
        pkgs.fuzzel
        pkgs.wl-clipboard
      ];
      text = /* bash */ ''
        selection="$(cliphist list | fuzzel --dmenu)" || exit 0
        printf '%s\n' "$selection" | cliphist decode | wl-copy
      '';
    };
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.clipboard;
  flake.nixosModules.clipboard =
    { pkgs, ... }:
    let
      cliphistService = description: typeArgument: {
        inherit description;

        partOf = singleton "graphical-session.target";
        after = singleton "graphical-session.target";
        wantedBy = singleton "graphical-session.target";

        serviceConfig = {
          Type = "simple";
          ExecStart = "${getExe' pkgs.wl-clipboard "wl-paste"}${typeArgument} --watch ${getExe pkgs.cliphist} -max-dedupe-search 10 -max-items 500 store";
          Restart = "on-failure";
        };
      };
    in
    {
      systemd.user.services.cliphist = cliphistService "Clipboard management daemon" " --type text";
      systemd.user.services.cliphist-images = cliphistService "Clipboard management daemon - images" " --type image";

      programs.niri.settings.binds."super+ctrl+v".action.spawn = getExe <| clipboard-history pkgs;
    };

  flake.homeModules.desktop = config.flake.homeModules.clipboard;
  flake.homeModules.clipboard =
    { pkgs, ... }:
    {
      packages = [
        pkgs.wl-clipboard
        pkgs.cliphist
        (clipboard-history pkgs)
      ];
    };
}
