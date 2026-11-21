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
    head
    init
    last
    optional
    reverseList
    singleton
    ;
  inherit (lib.meta) getExe getExe';
  inherit (lib.options) mkOption;
  inherit (lib.strings) concatStringsSep optionalString removePrefix;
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

      options.INITRD_SSH_HOST_KEY = mkOption {
        type = nullOr str;
        default = null;
        description = "SSH host public key of the initrd of the machine at this name.";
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

      options.INSTALL = mkOption {
        type = nullOr package;
        readOnly = true;
        default =
          if config.NIXOS == null then
            null
          else
            let
              inherit (config.NIXOS) pkgs;
              system = config.NIXOS.config;
              install = getExe' pkgs.coreutils "install";
            in
            pkgs.writers.writeNuBin "install-${config.HOSTNAME}" /* nu */ ''
              # Run as root on the target machine booted from a live ISO. Formats its disks.
              # `keys` holds the state that must exist before the first boot and never
              # enters the store: the agenix identity, the initrd host key and the sbctl PKI.
              def main [keys: path] {
                ${system.system.build.diskoScript}

                let identity = "${head system.age.identityPaths}"
                mkdir ("/mnt" + ($identity | path dirname))
                ^${install} --mode=0600 ($keys | path join ($identity | path basename)) ("/mnt" + $identity)

                ${optionalString system.boot.initrd.network.ssh.enable /* nu */ ''
                  ^${install} --mode=0600 ($keys | path join initrd_ssh_host_ed25519_key) /mnt${
                    removePrefix "/sysroot" <| head system.boot.initrd.network.ssh.hostKeys
                  }
                ''}

                ${optionalString (system.boot.lanzaboote.enable or false) /* nu */ ''
                  let pki = "/mnt${system.boot.lanzaboote.pkiBundle}"
                  mkdir ($pki | path dirname)
                  cp --recursive ($keys | path join sbctl) $pki
                ''}

                ${getExe' system.system.build.nixos-install "nixos-install"} --system ${system.system.build.toplevel} --no-root-passwd --no-channel-copy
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
              modules = [
                top.config.flake.nixosModules.iso

                # Offline install: the target system ships inside the image.
                {
                  environment.systemPackages = singleton config.INSTALL;
                  isoImage.storeContents = singleton config.NIXOS.config.system.build.toplevel;
                }
              ];
            }).config.system.build.isoImage;
        description = "Live ISO image of this system.";
      };

      options.SYSTEMS = mkOption {
        type = listOf raw;
        readOnly = true;
        # Only freeform children: walking into `NIXOS` would evaluate whole systems.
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
