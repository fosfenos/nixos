{ config, lib, ... }:
let
  inherit (lib.attrsets) genAttrs;
  inherit (lib.meta) getExe;
  inherit (lib.trivial) const flip;
in
{
  flake.homeModules.desktop = config.flake.homeModules.file-explorer;
  flake.homeModules.file-explorer =
    { pkgs, ... }:
    {
      packages = [
        pkgs.kdePackages.dolphin
        pkgs.kdePackages.ark
        pkgs.kdePackages.kio-extras

        # TERMINAL
        pkgs.yazi
      ];

      xdg.data.files."applications/yazi.desktop".text = /* ini */ ''
        [Desktop Entry]
        Hidden=true
      '';

      xdg.mime-apps.default-applications = {
        "inode/directory" = "org.kde.dolphin.desktop";
      }
      // flip genAttrs (const "org.kde.ark.desktop") [
        "application/gzip"
        "application/vnd.rar"
        "application/x-7z-compressed"
        "application/x-bzip2"
        "application/x-bzip2-compressed-tar"
        "application/x-cd-image"
        "application/x-compressed-tar"
        "application/x-tar"
        "application/x-xz"
        "application/x-xz-compressed-tar"
        "application/x-zstd-compressed-tar"
        "application/zip"
        "application/zstd"
      ];
    };

  flake.nixosModules.desktop = config.flake.nixosModules.file-explorer;
  flake.nixosModules.file-explorer =
    { pkgs, ... }:
    {
      programs.nushell.interactiveShellInit = /* nu */ ''
        alias y = ${getExe pkgs.yazi}
      '';

      programs.niri.settings.binds."super+d".action.spawn = getExe pkgs.kdePackages.dolphin;
    };
}
