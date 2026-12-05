{ config, ... }:
{
  flake.homeModules.desktop = config.flake.homeModules.shell-utils;
  flake.homeModules.shell-utils =
    { pkgs, ... }:
    {
      packages = [
        # SHELL UTILS
        pkgs.asciinema
        pkgs.btop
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

      xdg.data.files."applications/btop.desktop".text = /* ini */ ''
        [Desktop Entry]
        Hidden=true
      '';
    };
}
