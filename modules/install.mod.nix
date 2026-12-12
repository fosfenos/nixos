{ lib, self, ... }:
let
  inherit (lib.lists) head last;
  inherit (lib.meta) getExe getExe';
  inherit (lib.modules) mkIf;
  inherit (lib.options) mkSubmoduleOption;
  inherit (lib.strings) optionalString removePrefix;
in
{
  # `keys` packs exactly the state `install` reads, so both live here.
  options.flake.dns = mkSubmoduleOption { } (
    { config, options, ... }:
    let
      system = config.SYSTEM.config;
      initrdSsh = system.boot.initrd.network.ssh.enable;
      lanzaboote = system.boot.lanzaboote.enable or false;
    in
    {
      config.install = mkIf (options.SYSTEM.value != null) {
        PACKAGE =
          { pkgs, ... }:
          let
            install = getExe' pkgs.coreutils "install";
            cp = getExe' pkgs.coreutils "cp";
            ssh-keygen = getExe' pkgs.openssh "ssh-keygen";
          in
          pkgs.writers.writeNuBin config.install.HOSTNAME /* nu */ ''
            # Run as root on the target machine booted from a live ISO. Formats its disks.
            # `keys` holds the state that must exist before the first boot and never
            # enters the store. Keep a copy of it off this machine (`keys` makes one):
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
              # On FAT32 (ESP), permissions come from the mount mask (`fmask=0177`),
              # so avoid `install --mode`, whose `chmod` fails with EPERM without `quiet`.
              def install-key [source: path, target: path, --esp] {
                mkdir ($target | path dirname)
                if $esp {
                  ^${cp} $source $target
                } else {
                  ^${install} --mode=0600 $source $target
                }
                ^${ssh-keygen} -y -f $target | save --force ($target + ".pub")
              }

              install-key ($keys | path join ($identity | path basename)) ("/mnt" + $identity)

              ${optionalString initrdSsh /* nu */ ''
                install-key --esp ($keys | path join initrd_ssh_host_ed25519_key) "/mnt/boot${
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
      };

      config.keys = mkIf (options.SYSTEM.value != null) {
        PACKAGE =
          { pkgs, ... }:
          let
            install = getExe' pkgs.coreutils "install";
            cp = getExe' pkgs.coreutils "cp";
          in
          pkgs.writers.writeNuBin config.keys.HOSTNAME /* nu */ ''
            # Run as root on this machine. Packs the state `install` expects into one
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
      };
    }
  );
}
