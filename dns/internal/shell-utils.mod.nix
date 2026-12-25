{ node, ... }:
{
  PARENT.desktop.HOME = node.HOME;
  HOME =
    { pkgs, ... }:
    {
      packages = [
        # SHELL UTILS
        pkgs.asciinema
        pkgs.fastfetch
        pkgs.fd
        pkgs.jc
        pkgs.moreutils
        pkgs.openssl
        pkgs.p7zip
        pkgs.rclone
        pkgs.sd
        pkgs.timg
        pkgs.tokei

        # DEBUGGING
        pkgs.hyperfine
        pkgs.typos
        pkgs.gf
      ];
    };
}
