{ lib, ... }:
let
  inherit (lib.meta) getExe;
  inherit (lib.options) mkOption;
  inherit (lib.types) nullOr package;
in
{
  dns.node =
    { config, ... }:
    {
      options.DEPLOY = mkOption {
        type = nullOr package;
        readOnly = true;
        default =
          if config.NIXOS == null then
            null
          else
            let
              inherit (config.NIXOS) pkgs;
              toplevel = config.NIXOS.config.system.build.toplevel;
              ssh = getExe pkgs.openssh;
            in
            pkgs.writers.writeNuBin "deploy-${config.HOSTNAME}" /* nu */ ''
              def main [--mode: string = "switch", --ask] {
                if $mode not-in [ switch boot test dry-activate ] {
                  error make { msg: $"unknown mode: ($mode)" }
                }

                # Locally built paths are unsigned; root is a trusted user on the target.
                ${getExe config.NIXOS.config.nix.package} copy --no-check-sigs --substitute-on-destination --to ssh-ng://root@${config.HOSTNAME} ${toplevel} ${pkgs.dix}

                # Both closures only exist together on the target.
                ${ssh} root@${config.HOSTNAME} ${getExe pkgs.dix} --color=always diff /run/current-system ${toplevel}

                if $ask and (input "Activate? [y/N] " | str lowercase) != "y" {
                  return
                }

                if $mode in [ switch boot ] {
                  ${ssh} root@${config.HOSTNAME} ${toplevel}/sw/bin/nix build --no-link --profile /nix/var/nix/profiles/system ${toplevel}
                }

                # Transient unit: a dropped connection must not kill the activation halfway.
                ${ssh} root@${config.HOSTNAME} ${toplevel}/sw/bin/systemd-run --collect --no-ask-password --pipe --quiet --service-type=exec --unit=deploy-switch-to-configuration ${toplevel}/bin/switch-to-configuration $mode
              }
            '';
        description = "Script that copies this system to the host, shows the closure diff and activates it (`--mode switch|boot|test|dry-activate`, `--ask`).";
      };
    };
}
