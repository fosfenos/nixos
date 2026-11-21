{ lib, ... }:
let
  inherit (lib.attrsets) mapAttrs;
  inherit (lib.generators) toKeyValue;
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkDefault;
  inherit (lib.trivial) const;
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    {
      # `xdg-user-dir` for scripts that look the directories up.
      home.packages = singleton pkgs.xdg-user-dirs;

      # Hosts override single entries (e.g. directories on another disk).
      home.xdg.config.files."user-dirs.dirs" = {
        generator = toKeyValue { mkKeyValue = name: value: ''${name}="${value}"''; };
        value = mapAttrs (const mkDefault) {
          XDG_DESKTOP_DIR = config.home.directory;
          XDG_DOCUMENTS_DIR = "${config.home.directory}/documents";
          XDG_DOWNLOAD_DIR = "${config.home.directory}/downloads";
          XDG_MUSIC_DIR = "${config.home.directory}/music";
          XDG_PICTURES_DIR = "${config.home.directory}/pictures";
          XDG_PROJECTS_DIR = "${config.home.directory}/projects";
          XDG_PUBLICSHARE_DIR = "${config.home.directory}/Public";
          XDG_TEMPLATES_DIR = "${config.home.directory}/Templates";
          XDG_VIDEOS_DIR = "${config.home.directory}/videos";
        };
      };

      # Do not let xdg-user-dirs-update rewrite the file.
      home.xdg.config.files."user-dirs.conf".text = ''
        enabled=False
      '';

      home.files.downloads.type = "directory";
    };
}
