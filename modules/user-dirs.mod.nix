{ config, lib, ... }:
let
  inherit (lib.attrsets) mapAttrs;
  inherit (lib.generators) toKeyValue;
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkDefault;
  inherit (lib.trivial) const;
in
{
  flake.homeModules.desktop = config.flake.homeModules.user-dirs;
  flake.homeModules.user-dirs =
    { config, pkgs, ... }:
    {
      packages = singleton pkgs.xdg-user-dirs;

      # Hosts override single entries (e.g. directories on another disk).
      xdg.config.files."user-dirs.dirs" = {
        generator = toKeyValue { mkKeyValue = name: value: ''${name}="${value}"''; };
        value = mapAttrs (const mkDefault) {
          XDG_DESKTOP_DIR = config.directory;
          XDG_DOCUMENTS_DIR = "${config.directory}/documents";
          XDG_DOWNLOAD_DIR = "${config.directory}/downloads";
          XDG_MUSIC_DIR = "${config.directory}/music";
          XDG_PICTURES_DIR = "${config.directory}/pictures";
          XDG_PROJECTS_DIR = "${config.directory}/projects";
          XDG_PUBLICSHARE_DIR = "${config.directory}/Public";
          XDG_TEMPLATES_DIR = "${config.directory}/Templates";
          XDG_VIDEOS_DIR = "${config.directory}/videos";
        };
      };

      # Do not let xdg-user-dirs-update rewrite the file.
      xdg.config.files."user-dirs.conf".text = /* ini */ ''
        enabled=False
      '';

      files.downloads.type = "directory";
    };
}
