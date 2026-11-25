{ lib, self, ... }:
let
  inherit (lib.lists) head last;
  inherit (lib.meta) getExe getExe';
  inherit (lib.options) mkOption;
  inherit (lib.strings) optionalString removePrefix;
  inherit (lib.types) nullOr package;
in
{
  # `KEYS` packs exactly the state `INSTALL` reads, so both live here.
  dns.node =
    { config, ... }:
    {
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
                  install-key ($keys | path join initrd_ssh_host_ed25519_key) "/mnt/boot${
                    removePrefix "/esp" <| head system.boot.initrd.network.ssh.hostKeys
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
                let archive = mktemp --tmpdir-path /dev/shm
                let identity = "${head system.age.identityPaths}"

                # `finally` also runs when a step fails (a mistyped passphrase, a missing
                # key), and the error still propagates.
                try {
                  ^${install} --mode=0600 $identity ($staging | path join ($identity | path basename))

                  ${optionalString initrdSsh /* nu */ ''
                    ^${install} --mode=0600 "/boot${
                      removePrefix "/esp" <| head system.boot.initrd.network.ssh.hostKeys
                    }" ($staging | path join initrd_ssh_host_ed25519_key)
                  ''}

                  ${optionalString lanzaboote /* nu */ ''
                    ^${cp} --recursive --no-target-directory "${system.boot.lanzaboote.pkiBundle}" ($staging | path join sbctl)
                  ''}

                  if $deploy_key != null {
                    ^${install} --mode=0600 $deploy_key ($staging | path join deploy_ed25519)
                  }

                  # Two steps, not a pipe: a pipeline only fails on its last command, so a
                  # failing `tar` would still leave a truncated bundle behind.
                  ^${getExe pkgs.gnutar} --create --file $archive --directory $staging .
                  ^${getExe pkgs.age} --passphrase --output $output $archive
                } finally {
                  rm --recursive --permanent $staging $archive
                }
              }
            '';
        description = "Script that packs this machine's keys into the encrypted bundle `INSTALL` and `rescue-install` read.";
      };
    };
}
