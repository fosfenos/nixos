{
  lib,
  pkgs,
  config,
  ...
}:
let
  inherit (lib.meta) getExe;
  inherit (lib.modules) mkDefault;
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
    documents = mkDefault "${config.home.homeDirectory}/documents";
    download = "${config.home.homeDirectory}/downloads";
    music = mkDefault "${config.home.homeDirectory}/music";
    pictures = mkDefault "${config.home.homeDirectory}/pictures";
    videos = "${config.home.homeDirectory}/videos";

    extraConfig.PROJECTS = mkDefault "${config.home.homeDirectory}/projects";
  };

  home.activation.ensureDirs = /* bash */ ''
    mkdir -p "${config.home.homeDirectory}/downloads"
  '';

  home.pointerCursor = {
    enable = true;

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
