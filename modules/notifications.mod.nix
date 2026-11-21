{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      environment.systemPackages = singleton pkgs.libnotify;
    };
}
