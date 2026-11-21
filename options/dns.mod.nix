top@{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.attrsets) attrValues filterAttrs listToAttrs;
  inherit (lib.lists)
    concatMap
    drop
    init
    last
    optional
    reverseList
    singleton
    ;
  inherit (lib.meta) getExe getExe';
  inherit (lib.options) mkOption;
  inherit (lib.strings) concatStringsSep;
  inherit (lib.types)
    deferredModule
    listOf
    nullOr
    package
    raw
    str
    submodule
    ;
  inherit (lib.types.dns)
    children
    ipv4
    ipv6
    name
    rrset
    ;

  node =
    { config, options, ... }:
    {
      freeformType = children <| submodule node;

      # RECORDS
      options.A = mkOption {
        type = rrset ipv4;
        default = [ ];
        description = "IPv4 addresses of this name.";
      };

      options.AAAA = mkOption {
        type = rrset ipv6;
        default = [ ];
        description = "IPv6 addresses of this name.";
      };

      options.CNAME = mkOption {
        type = nullOr str;
        default = null;
        description = "Canonical name this name is an alias of.";
      };

      options.TXT = mkOption {
        type = rrset str;
        default = [ ];
        description = "Text records of this name.";
      };

      # MACHINE
      options.SYSTEM = mkOption {
        type = nullOr deferredModule;
        default = null;
        description = "NixOS module of the machine at this name. Definitions from several files merge.";
      };

      options.SSH_HOST_KEY = mkOption {
        type = nullOr str;
        default = null;
        description = "SSH host public key of the machine at this name.";
      };

      # DERIVED
      options.FQDN = mkOption {
        type = name;
        readOnly = true;
        # Drops `flake` and `dns` in front and the option's own name at the end.
        default = options.FQDN.loc |> init |> drop 2;
        description = "Root-first labels of this name.";
      };

      options.HOSTNAME = mkOption {
        type = str;
        readOnly = true;
        default = config.FQDN |> reverseList |> concatStringsSep ".";
        description = "This name rendered without the trailing dot.";
      };

      options.NIXOS = mkOption {
        type = nullOr raw;
        readOnly = true;
        default =
          if config.SYSTEM == null then
            null
          else
            inputs.nixpkgs.lib.nixosSystem {
              modules = [
                config.SYSTEM
                {
                  networking.hostName = last config.FQDN;
                  networking.domain =
                    config.FQDN
                    |> init
                    |> reverseList
                    |> concatStringsSep ".";
                }
              ];
            };
        description = "The evaluated NixOS system of `SYSTEM`.";
      };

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
              # Deploys the system built in the same evaluation as this script.
              def main [--mode: string = "switch"] {
                if $mode not-in [ switch boot test dry-activate ] {
                  error make { msg: $"unknown mode: ($mode)" }
                }

                # Locally built paths are unsigned; root is a trusted user on the target.
                ${getExe config.NIXOS.config.nix.package} copy --no-check-sigs --substitute-on-destination --to ssh-ng://root@${config.HOSTNAME} ${toplevel}

                if $mode in [ switch boot ] {
                  ${ssh} root@${config.HOSTNAME} ${toplevel}/sw/bin/nix build --no-link --profile /nix/var/nix/profiles/system ${toplevel}
                }

                ${ssh} root@${config.HOSTNAME} ${toplevel}/bin/switch-to-configuration $mode
              }
            '';
        description = "Script that copies this system to the host and activates it (`--mode switch|boot|test|dry-activate`).";
      };

      options.INSTALL = mkOption {
        type = nullOr package;
        readOnly = true;
        default =
          if config.NIXOS == null then
            null
          else
            config.NIXOS.pkgs.writers.writeNuBin "install-${config.HOSTNAME}" /* nu */ ''
              # Run as root on the target machine booted from a live ISO. Formats its disks.
              def main [] {
                ${config.NIXOS.config.system.build.diskoScript}
                ${getExe' config.NIXOS.config.system.build.nixos-install "nixos-install"} --system ${config.NIXOS.config.system.build.toplevel} --no-root-passwd --no-channel-copy
              }
            '';
        description = "Script that formats the disks and installs this system, run from a live ISO.";
      };

      options.IMAGE = mkOption {
        type = nullOr package;
        readOnly = true;
        default =
          if config.NIXOS == null then
            null
          else
            (config.NIXOS.extendModules {
              modules = singleton top.config.flake.nixosModules.iso;
            }).config.system.build.isoImage;
        description = "Live ISO image of this system.";
      };

      options.SYSTEMS = mkOption {
        type = listOf raw;
        readOnly = true;
        # Walks only freeform children: a generic recursive walk would descend
        # into `NIXOS` and evaluate whole systems.
        default =
          optional (config.SYSTEM != null) config
          ++ (
            config
            |> filterAttrs (name: _: !(options ? ${name}))
            |> attrValues
            |> concatMap ({ SYSTEMS, ... }: SYSTEMS)
          );
        description = "This node and its descendants that define a `SYSTEM`.";
      };
    };
in
{
  options.flake.dns = mkOption {
    type = submodule node;
    default = { };
    description = "DNS-shaped tree of names, root label first (`sibila.home.arpa` is `arpa.home.sibila`).";
  };

  config.flake.nixosConfigurations =
    config.flake.dns.SYSTEMS
    |> map (
      { FQDN, NIXOS, ... }:
      {
        name = last FQDN;
        value = NIXOS;
      }
    )
    |> listToAttrs;
}
