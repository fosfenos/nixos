{ pkgs, ... }:
{
  imports = [
    ./programs
  ];

  home.packages = [
    # kubernetes
    pkgs.kubectl
    pkgs.kubernetes-helm

    # media
    pkgs.mpv
    pkgs.yt-dlp
    pkgs.streamlink
    pkgs.obs-studio

    # shell utils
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

    # clipboard
    pkgs.wl-clipboard
    pkgs.cliphist

    # screenshot
    pkgs.grim
    pkgs.slurp
    pkgs.swappy

    # wisdom
    pkgs.cowsay
    (pkgs.fortune.override { withOffensive = true; })

    # dev tools

    # c
    pkgs.clang
    pkgs.clang-tools
    pkgs.lld

    # go
    pkgs.go

    # rust
    pkgs.cargo-deny
    pkgs.cargo-expand
    pkgs.cargo-fuzz
    pkgs.cargo-nextest

    pkgs.evcxr

    pkgs.taplo

    pkgs.cargo
    pkgs.clippy
    pkgs.rust-analyzer
    pkgs.rustc
    pkgs.rustfmt

    # haskell
    pkgs.ghc
    pkgs.hlint
    pkgs.ghcid

    # python
    pkgs.python3
    pkgs.uv

    # debugging
    pkgs.hyperfine
    pkgs.typos
    pkgs.gf
  ];
}
