{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  persist.mountpoints = singleton "/var/lib/syncthing";

  services.syncthing.enable = true;
}
