{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  # Kept apart from `base` so the rescue image can share it without importing any host.
  flake.nixosModules.regdom = {
    hardware.wirelessRegulatoryDatabase = true;

    # Without the country, 5 GHz channels stay disabled.
    boot.extraModprobeConfig = /* modprobe */ ''
      options cfg80211 ieee80211_regdom="BR"
    '';
  };

  flake.nixosModules.base.imports = singleton config.flake.nixosModules.regdom;
}
