{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.hm.dag) entryAfter;
  inherit (lib.meta) getExe';
in
{
  home.packages = [
    pkgs.kdePackages.kservice
    pkgs.kde-gruvbox
  ];

  home.activation.rebuildKsycoca = entryAfter [ "linkGeneration" ] ''
    run ${getExe' pkgs.kdePackages.kservice "kbuildsycoca6"} --noincremental
  '';

  home.file.".config/kdeglobals".text = /* ini */ ''
    [General]
    ColorScheme=Gruvbox
    Name=Gruvbox

    [KDE]
    widgetStyle=Breeze
  '';
}
