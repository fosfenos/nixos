{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.hm.dag) entryAfter;
  inherit (lib.meta) getExe';
in
{
  home.packages = singleton pkgs.kdePackages.kservice;

  home.activation.rebuildKsycoca = entryAfter [ "linkGeneration" ] ''
    run ${getExe' pkgs.kdePackages.kservice "kbuildsycoca6"} --noincremental
  '';
}
