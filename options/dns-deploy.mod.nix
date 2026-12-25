{ lib, ... }:
let
  inherit (lib.lists) last;
  inherit (lib.meta) getExe getExe';
  inherit (lib.modules) mkIf;
  inherit (lib.options) mkSubmoduleOption;
  inherit (lib.strings) toJSON;

  # Shared by `deploy` and `rollback`: the same commands run here when the target
  # is this machine, and over SSH as root otherwise.
  prelude =
    { config, pkgs }:
    pkgs.writeText "${config.HOSTNAME}-deployment.nu" /* nu */ ''
      export const system = "/nix/var/nix/profiles/system" | path parse

      export def is-local [] {
        (sys host | get hostname) == ${toJSON <| last config.FQDN}
      }

      export def run-target [command: list<string>, --escalate] {
        if (is-local) {
          let escalation = if $escalate and not (is-admin) {
            [${getExe' pkgs.systemd "run0"}]
          } else {
            []
          }
          run-external ...$escalation ...$command
        } else {
          run-external ${getExe pkgs.openssh} ${toJSON "root@${config.HOSTNAME}"} ...$command
        }
      }

      export def validate-mode [mode: string] {
        let valid = [switch boot test dry-activate]
        if $mode not-in $valid {
          error make { msg: $"unknown mode '($mode)'; expected one of ($valid | str join ', ')" }
        }
      }

      # Locally built paths are unsigned; root is a trusted user on the target.
      # Runs here: the Nix the machines run (`nix.package`), for this platform.
      export def copy-to-target [...paths: string] {
        if not (is-local) {
          ^${getExe pkgs.nixVersions.latest} copy --no-check-sigs --substitute-on-destination --to ${toJSON "ssh-ng://root@${config.HOSTNAME}"} ...$paths
        }
      }

      # Both closures only exist together on the target, so its own `dix` runs there.
      export def dix-against [toplevel: string] {
        copy-to-target ${config.SYSTEM.pkgs.dix}
        run-target [${getExe config.SYSTEM.pkgs.dix} --color=always diff /run/current-system $toplevel]
      }

      export def confirm [ask: bool] {
        not $ask or (input "Activate? [y/N] " | str lowercase) == "y"
      }

      # Transient unit: a dropped connection must not kill the activation halfway.
      export def activate [toplevel: string, mode: string] {
        run-target --escalate [
          $"($toplevel)/sw/bin/systemd-run" --collect --no-ask-password --wait --quiet
          --property=StandardOutput=journal --property=StandardError=journal
          --service-type=exec --unit=deploy-switch-to-configuration
          $"($toplevel)/bin/switch-to-configuration" $mode
        ]
      }
    '';
in
{
  options.flake.dns = mkSubmoduleOption { } (
    { config, options, ... }:
    {
      config.deploy = mkIf (options.SYSTEM.value != null) {
        PACKAGE =
          { pkgs, ... }:
          pkgs.writers.writeNuBin config.deploy.HOSTNAME /* nu */ ''
            use ${prelude { inherit config pkgs; }} *

            # Copies this system to the host (unless it is this machine), shows the
            # closure diff and activates it.
            def main [--mode: string = "switch", --ask] {
              validate-mode $mode

              let toplevel = "${config.SYSTEM.config.system.build.toplevel}"

              copy-to-target $toplevel
              dix-against $toplevel

              if not (confirm $ask) {
                return
              }

              if $mode in [switch boot] {
                run-target --escalate [$"($toplevel)/sw/bin/nix" build --no-link --profile ($system | path join) $toplevel]
              }

              activate $toplevel $mode
            }
          '';
      };

      config.rollback = mkIf (options.SYSTEM.value != null) {
        PACKAGE =
          { pkgs, ... }:
          pkgs.writers.writeNuBin config.rollback.HOSTNAME /* nu */ ''
            use ${prelude { inherit config pkgs; }} *

            def input-version [] {
              let current = run-target [/run/current-system/sw/bin/readlink ($system | path join)]
              | str trim
              | parse $"($system.stem)-{version}-link"
              | get 0.version
              | into int

              let generations = run-target [/run/current-system/sw/bin/nix profile history --profile ($system | path join)]
              | ansi strip
              | lines
              | parse --regex '^Version (?P<version>\d+) \((?P<date>[^)]+)\)'
              | into int version
              | into datetime date
              | sort-by version --reverse

              if ($generations | is-empty) {
                error make { msg: "no system generations" }
              }

              $generations
              | insert current { $in.version == $current }
              | input list
              | get --optional version
            }

            # Activates an earlier generation of the host's system profile, asked
            # interactively when `version` is not given.
            def main [version?: int, --mode: string = "switch", --ask] {
              validate-mode $mode

              let version = if $version != null { $version } else { input-version }
              if $version == null {
                return
              }

              let toplevel = $system | update stem { $"($in)-($version)-link" } | path join

              dix-against $toplevel

              if not (confirm $ask) {
                return
              }

              if $mode in [switch boot] {
                run-target --escalate [$"($toplevel)/sw/bin/nix" profile rollback --profile ($system | path join) --to ($version | into string)]
              }

              activate $toplevel $mode
            }
          '';
      };
    }
  );
}
