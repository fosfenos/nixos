{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe getExe';
  inherit (lib.strings) escapeShellArg;
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.direnv;
  flake.nixosModules.direnv =
    { config, pkgs, ... }:
    let
      mkdir = getExe' pkgs.coreutils "mkdir";
      stat = getExe' pkgs.coreutils "stat";
    in
    {
      assertions = singleton {
        assertion = config.programs.nh.flake != null;
        message = "`direnv` requires `programs.nh.flake` to locate the system flake.";
      };

      # Also installs the nushell `pre_prompt` hook (`enableNushellIntegration`).
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;

        # `use environment <name>`: rebuilt only when the sources below change.
        direnvrcExtra = /* bash */ ''
          use_environment() {
            local name=$1
            local flake=${escapeShellArg config.programs.nh.flake}
            local link=.direnv/environment-$name
            local sources=(
              "$flake/flake.nix"
              "$flake/flake.output.nix"
              "$flake/flake.lock"
              "$flake/lib/generators.nix"
              "$flake/dns/internal/env/$name.mod.nix"
            )

            watch_file "''${sources[@]}"

            local built=0
            [[ -e $link ]] && built=$(${stat} --format=%Y "$link")

            local source
            for source in "''${sources[@]}"; do
              if [[ -e $source ]] && (( $(${stat} --format=%Y "$source") > built )); then
                ${mkdir} --parents .direnv
                ${getExe config.nix.package} build --out-link "$link" "$flake#dns.internal.env.$name" || return 1
                break
              fi
            done

            PATH_add "$link/bin"
          }
        '';
      };
    };
}
