{
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.meta) getExe;
  inherit (lib.lists) singleton;

  clipboard-history = pkgs.writeShellApplication {
    name = "clipboard-history";
    runtimeInputs = [
      pkgs.cliphist
      pkgs.fuzzel
      pkgs.wl-clipboard
    ];
    text = /* bash */ ''
      cliphist list | fuzzel --dmenu | cliphist decode | wl-copy
    '';
  };
in
{
  services.cliphist.enable = true;

  home.packages = singleton clipboard-history;

  programs.niri.settings.binds = {
    "super+ctrl+v".action.spawn = getExe clipboard-history;
  };
}
