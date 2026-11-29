{ config, ... }:
{
  flake.homeModules.desktop = config.flake.homeModules.shell-utils;
  flake.homeModules.shell-utils =
    { pkgs, ... }:
    {
      packages = [
        # KUBERNETES
        pkgs.kubectl
        pkgs.kubernetes-helm

        # SHELL UTILS
        pkgs.asciinema
        pkgs.fastfetch
        pkgs.fd
        pkgs.jc
        pkgs.moreutils
        pkgs.openssl
        pkgs.p7zip
        pkgs.gnutar
        pkgs.rclone
        pkgs.sd
        pkgs.timg
        pkgs.tokei
        pkgs.uutils-coreutils-noprefix
        pkgs.btop

        # WISDOM
        pkgs.cowsay
        (pkgs.fortune.override { withOffensive = true; })

        # DEBUGGING
        pkgs.hyperfine
        pkgs.typos
        pkgs.gf
      ];
    };
}
