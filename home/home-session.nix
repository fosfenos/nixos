{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib.meta) getExe;
in
{
  home.sessionVariables = {
    EDITOR = getExe pkgs.helix;
    VISUAL = getExe pkgs.helix;
    BROWSER = "helium";
    TERMINAL = getExe pkgs.ghostty;
  };

  xdg.userDirs = {
    enable = true;
    createDirectories = false;
    setSessionVariables = false;

    desktop = "${config.home.homeDirectory}";
    documents = "${config.home.homeDirectory}/documents";
    download = "${config.home.homeDirectory}/downloads";
    music = "${config.home.homeDirectory}/music";
    pictures = "${config.home.homeDirectory}/pictures";
    videos = "${config.home.homeDirectory}/videos";

    extraConfig = {
      PROJECTS = "${config.home.homeDirectory}/projects";
    };
  };

  home.activation.ensureDirs = ''
    mkdir -p \
      "${config.home.homeDirectory}/animes" \
      "${config.home.homeDirectory}/books" \
      "${config.home.homeDirectory}/documents" \
      "${config.home.homeDirectory}/downloads" \
      "${config.home.homeDirectory}/films" \
      "${config.home.homeDirectory}/games" \
      "${config.home.homeDirectory}/music" \
      "${config.home.homeDirectory}/nixos" \
      "${config.home.homeDirectory}/pictures" \
      "${config.home.homeDirectory}/projects" \
      "${config.home.homeDirectory}/videos"
  '';

  home.pointerCursor = {
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 16;

    gtk.enable = true;
    x11.enable = true;
  };

  gtk = {
    enable = true;

    iconTheme = {
      name = "Gruvbox-Plus-Dark";
      package = pkgs.gruvbox-plus-icons;
    };
  };
}
