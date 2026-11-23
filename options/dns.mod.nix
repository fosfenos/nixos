{
  config,
  inputs,
  lib,
  self,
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
              initrdSsh = system.boot.initrd.network.ssh.enable;
              lanzaboote = system.boot.lanzaboote.enable or false;
              install = getExe' pkgs.coreutils "install";
              cp = getExe' pkgs.coreutils "cp";
              ssh-keygen = getExe' pkgs.openssh "ssh-keygen";
            in
            pkgs.writers.writeNuBin "install-${config.HOSTNAME}" /* nu */ ''
              # Run as root on the target machine booted from a live ISO. Formats its disks.
              # `keys` holds the state that must exist before the first boot and never
              # enters the store. Keep a copy of it off this machine:
              #
              #   ssh_host_ed25519_key         agenix identity and SSH host key
              #   initrd_ssh_host_ed25519_key  initrd SSH host key (servers)
              #   sbctl/                       Secure Boot PKI (lanzaboote)
              def main [keys: path] {
                let identity = "${head system.age.identityPaths}"

                # Checked before formatting: a wrong `keys` must not cost the disk.
                let missing = [
                  ($identity | path basename)
                  ${optionalString initrdSsh ''"initrd_ssh_host_ed25519_key"''}
                  ${optionalString lanzaboote ''"sbctl"''}
                ] | where {|name| not ($keys | path join $name | path exists) }
                if ($missing | is-not-empty) {
                  error make { msg: $"missing in ($keys): ($missing | str join ', ')" }
                }

                ${system.system.build.diskoScript}

                # Only the private key is kept; the public half is derived from it.
                def install-key [source: path, target: path] {
                  mkdir ($target | path dirname)
                  ^${install} --mode=0600 $source $target
                  ^${ssh-keygen} -y -f $target | save --force ($target + ".pub")
                }

                install-key ($keys | path join ($identity | path basename)) ("/mnt" + $identity)

                ${optionalString initrdSsh /* nu */ ''
                  install-key ($keys | path join initrd_ssh_host_ed25519_key) "/mnt${
                    removePrefix "/sysroot" <| head system.boot.initrd.network.ssh.hostKeys
                  }"
                ''}

                ${optionalString lanzaboote /* nu */ ''
                  let pki = "/mnt${system.boot.lanzaboote.pkiBundle}"
                  mkdir ($pki | path dirname)
                  ^${cp} --recursive --no-target-directory ($keys | path join sbctl) $pki
                ''}

                # Built straight into /mnt: the live store is RAM, and this script stays
                # small because it does not reference the system closure.
                ${getExe' system.system.build.nixos-install "nixos-install"} --flake "${self}#${last config.FQDN}" --no-root-passwd --no-channel-copy
              }
            '';
        description = "Script that formats the disks and installs this system from the flake, run from a live ISO. Takes a `keys` directory with `ssh_host_ed25519_key`, `initrd_ssh_host_ed25519_key` (if the initrd runs SSH) and `sbctl/` (if lanzaboote is enabled), as made by `KEYS`.";
      };

      options.KEYS = mkOption {
        type = nullOr package;
        readOnly = true;
        default =
          if config.NIXOS == null then
            null
          else
            let
              inherit (config.NIXOS) pkgs;
              system = config.NIXOS.config;
              initrdSsh = system.boot.initrd.network.ssh.enable;
              lanzaboote = system.boot.lanzaboote.enable or false;
              install = getExe' pkgs.coreutils "install";
              cp = getExe' pkgs.coreutils "cp";
            in
            pkgs.writers.writeNuBin "keys-${config.HOSTNAME}" /* nu */ ''
              # Run as root on this machine. Packs the state `INSTALL` expects into one
              # passphrase-encrypted file, with the same names it reads them by.
              def main [
                --deploy-key: path # Read-only key for the private flake repository.
                --output: path = "${last config.FQDN}-keys.tar.age"
              ] {
                # In RAM: a failure halfway must not leave plaintext keys on a persistent disk.
                let staging = mktemp --directory --tmpdir-path /dev/shm
                let identity = "${head system.age.identityPaths}"

                ^${install} --mode=0600 $identity ($staging | path join ($identity | path basename))

                ${optionalString initrdSsh /* nu */ ''
                  ^${install} --mode=0600 "${
                    removePrefix "/sysroot" <| head system.boot.initrd.network.ssh.hostKeys
                  }" ($staging | path join initrd_ssh_host_ed25519_key)
                ''}

                ${optionalString lanzaboote /* nu */ ''
                  ^${cp} --recursive --no-target-directory "${system.boot.lanzaboote.pkiBundle}" ($staging | path join sbctl)
                ''}

                if $deploy_key != null {
                  ^${install} --mode=0600 $deploy_key ($staging | path join deploy_ed25519)
                }

                ^${getExe pkgs.gnutar} --create --directory $staging . | ^${getExe pkgs.age} --passphrase --output $output
                rm --recursive --permanent $staging
              }
            '';
        description = "Script that packs this machine's keys into the encrypted bundle `INSTALL` and `rescue-install` read.";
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
