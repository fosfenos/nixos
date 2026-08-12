{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe getExe';

  niri = getExe' pkgs.niri "niri";
  notify-send = getExe' pkgs.libnotify "notify-send";

  toggleDisplay = pkgs.writers.writeNuBin "toggle-display" ''
    let outputs = (^${niri} msg --json outputs | from json)
    let names = ($outputs | columns)

    if not ("HDMI-A-4" in $names) or not ("HDMI-A-3" in $names) {
      ^${notify-send} "Toggle Display" "HDMI-A-4 ou HDMI-A-3 não está conectado — troca cancelada."
      exit 1
    }

    let dp-on = ($outputs | get "HDMI-A-4" | get logical) != null
    let hdmi-on = ($outputs | get "HDMI-A-3" | get logical) != null

    if $dp-on {
      ^${niri} msg output HDMI-A-4 off
      ^${niri} msg output HDMI-A-3 on
    } else if $hdmi-on {
      ^${niri} msg output HDMI-A-3 off
      ^${niri} msg output HDMI-A-4 on
    } else {
      ^${notify-send} "Toggle Display" "Nenhum dos dois displays está ligado — troca cancelada."
    }
  '';
in
{
  home.packages = singleton toggleDisplay;

  programs.niri.settings.binds = {
    "super+shift+d".action.spawn = getExe toggleDisplay;
  };
}
