{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkDefault;
in
{
  persist.mountpoints = singleton "/var/lib/syncthing";

  services.syncthing.enable = mkDefault true;
}
