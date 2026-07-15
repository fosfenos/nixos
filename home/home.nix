{ ... }:
{
  imports = [
    ./home-session.nix
    ./pkgs.nix
  ];

  home.username = "andi";
  home.homeDirectory = "/home/andi";

  programs.home-manager.enable = true;

  xdg.mimeApps.enable = true;

  home.stateVersion = "25.11";
}
