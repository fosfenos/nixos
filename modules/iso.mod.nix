top@{ inputs, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  # Generic rescue image, shared by every host and independent of their configurations:
  # nothing a host declares (disks, desktop, services, secrets) reaches the live system.
  # Build with `nix build .#nixosConfigurations.rescue.config.system.build.isoImage`.
  flake.nixosConfigurations.rescue = inputs.nixpkgs.lib.nixosSystem {
    modules = singleton (
      { config, pkgs, ... }:
      {
        # NetworkManager (`nmtui`) comes from the installer profile.
        imports = [
          (inputs.nixpkgs + /nixos/modules/installer/cd-dvd/installation-cd-minimal.nix)
          top.config.flake.nixosModules.regdom
        ];

        nixpkgs.hostPlatform = "x86_64-linux";

        isoImage.makeEfiBootable = true;
        isoImage.makeUsbBootable = true;

        # PACKAGES
        environment.systemPackages = [
          pkgs.age
          pkgs.git
          pkgs.iw
          pkgs.pciutils
          pkgs.sbctl
          pkgs.smartmontools
          pkgs.tcpdump
          pkgs.usbutils

          (pkgs.writers.writeNuBin "rescue-install" /* nu */ ''
            # Installs `host` from the flake with the keys bundle made by its `dns.arpa.home.<host>.keys`.
            # The bundle is decrypted into /tmp, which lives in RAM on the live system.
            def main [
              host: string
              bundle: path
              --flake: string = "git+ssh://git@codeberg.org/quimera/NixOS"
            ] {
              # The live session logs in as `nixos`; disko and nixos-install need root.
              if not (is-admin) {
                error make { msg: "run as root: sudo rescue-install <host> <bundle>" }
              }

              let keys = mktemp --directory
              ^${getExe pkgs.age} --decrypt $bundle | ^${getExe pkgs.gnutar} --extract --directory $keys

              if not ($keys | path join deploy_ed25519 | path exists) {
                error make { msg: "the bundle has no deploy_ed25519: rerun dns.arpa.home.<host>.keys with --deploy-key" }
              }

              # The repository is private: fetch it with the deploy key from the bundle.
              with-env {
                GIT_SSH_COMMAND: $"${getExe pkgs.openssh} -i ($keys | path join deploy_ed25519) -o IdentitiesOnly=yes"
              } {
                ^${getExe config.nix.package} run $"($flake)#dns.arpa.home.($host).install" -- $keys
              }
            }
          '')
        ];

        # PROGRAM CONFIGURATION
        # The flake uses pipe operators.
        nix.settings.experimental-features = [
          "nix-command"
          "flakes"
          "pipe-operators"
        ];

        # SHA256:mIlxA9k46MmM6qdJOdMnAQpzGxF4WIVVL+fj+wZbw0g, as published by Codeberg.
        programs.ssh.knownHosts."codeberg.org".publicKey =
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIVIC02vnjFyL+I4RHfvIGNtOgJMe769VTF1VR4EB3ZB";
      }
    );
  };
}
