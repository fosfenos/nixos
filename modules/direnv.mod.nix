{ lib, ... }:
let
  inherit (lib.meta) getExe getExe';
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    let
      stat = getExe' pkgs.coreutils "stat";
    in
    {
      # Also installs the nushell `pre_prompt` hook (`enableNushellIntegration`).
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;

        # `use environment <name>`: rebuilt only when the sources below change.
        direnvrcExtra = /* bash */ ''
          use_environment() {
            local name=$1
            local flake=${config.programs.nh.flake}
            local link=.direnv/environment-$name
            local sources=("$flake/flake.lock" "$flake/packages/environments.mod.nix")

            watch_file "''${sources[@]}"

            local built=0
            [[ -L $link ]] && built=$(${stat} --format=%Y "$link")

            local source
            for source in "''${sources[@]}"; do
              if (( $(${stat} --format=%Y "$source") > built )); then
                ${getExe config.nix.package} build --out-link "$link" "$flake#$name" || return 1
                break
              fi
            done

            PATH_add "$link/bin"
          }
        '';
      };

      programs.nushell.interactiveShellInit = /* nu */ ''
        use std/config *

        # Initialize the PWD hook as an empty list if it doesn't exist
        $env.config.hooks.env_change.PWD = $env.config.hooks.env_change.PWD? | default []

        $env.config.hooks.env_change.PWD ++= [{||
          if (which direnv | is-empty) {
            # if direnv isn't installed, do nothing
            return
          }

          direnv export json | from json | default {} | load-env
          # if direnv changes the PATH, it will become a string and we need to re-convert it to a list
          $env.PATH = do (env-conversions).path.from_string $env.PATH
        }]
      '';
    };
}
