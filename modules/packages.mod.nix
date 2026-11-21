{
  # Tools that need nothing besides being installed.
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      home.packages = [
        # KUBERNETES
        pkgs.kubectl
        pkgs.kubernetes-helm

        # MEDIA
        pkgs.mpv
        pkgs.yt-dlp
        pkgs.streamlink
        pkgs.obs-studio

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
        pkgs.yazi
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
