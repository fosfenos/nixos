{ config, lib, ... }:
let
  inherit (lib.meta) getExe getExe';
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.direnv;
  flake.nixosModules.direnv =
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
            local sources=(
              "$flake/flake.lock"
              "$flake/lib/generators.nix"
              "$flake/options/dns-bazel.mod.nix"
              "$flake/packages/environments.mod.nix"
            )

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
    };
}
