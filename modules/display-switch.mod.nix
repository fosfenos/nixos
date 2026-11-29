{ config, lib, ... }:
let
  inherit (lib.attrsets) mapAttrsToList;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe getExe';
  inherit (lib.trivial) mapNullable;

  toggleDisplay =
    pkgs: programs:
    let
      niri = getExe programs.niri.package;
      notify-send = getExe' pkgs.libnotify "notify-send";

      # niri-flake renders only `off` for disabled outputs, dropping mode and
      # scale, so the script applies them when enabling an output.
      # Remove once the fork renders those settings alongside `off`.
      outputs =
        pkgs.writers.writeJSON "niri-outputs.json"
        <| mapAttrsToList (name: output: {
          inherit name;
          inherit (output) scale;
          mode = mapNullable (
            {
              width,
              height,
              refresh,
              ...
            }:
            {
              inherit width height refresh;
            }
          ) output.mode;
        }) programs.niri.settings.outputs;

    in
    pkgs.writers.writeNuBin "toggle-display" /* nu */ ''
      def notify [message: string] {
        ^${notify-send} "Toggle Display" $message
      }

      # Outputs declared in the niri settings, identified as "make model serial"
      let declared = open ${outputs}

      # Connected outputs, resolved to their current connector
      let connected = (
        ^${niri} msg --json outputs
        | from json
        | values
        | each {|output|
            {
              id: $"($output.make) ($output.model) ($output.serial | default 'Unknown')"
              connector: $output.name
              enabled: ($output.logical != null)
            }
          }
      )

      let missing = $declared | where name not-in ($connected | get id) | get name
      if ($missing | is-not-empty) {
        notify $"Não conectado: ($missing | str join ', ') — troca cancelada."
        exit 1
      }

      let states = $declared | each {|output|
        $connected | where id == $output.name | first | merge $output
      }
      let active = $states | enumerate | where {|row| $row.item.enabled }

      if ($active | length) != 1 {
        notify "É preciso exatamente uma tela ligada — troca cancelada."
        exit 1
      }

      let current = $active | first
      let next = $states | get (($current.index + 1) mod ($states | length))

      # Enable the next output first so niri never runs without an output
      ^${niri} msg output $next.connector on

      if $next.mode != null {
        let refresh = if $next.mode.refresh != null { $"@($next.mode.refresh)" } else { "" }
        ^${niri} msg output $next.connector mode $"($next.mode.width)x($next.mode.height)($refresh)"
      }

      if $next.scale != null {
        ^${niri} msg output $next.connector scale ($next.scale | into string)
      }

      ^${niri} msg output $current.item.connector off
    '';
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.display-switch;
  flake.nixosModules.display-switch =
    { config, pkgs, ... }:
    {
      programs.niri.settings.binds."super+shift+d".action.spawn =
        getExe <| toggleDisplay pkgs config.programs;
    };

  flake.homeModules.desktop = config.flake.homeModules.display-switch;
  flake.homeModules.display-switch =
    { osConfig, pkgs, ... }:
    {
      packages = singleton <| toggleDisplay pkgs osConfig.programs;
    };
}
