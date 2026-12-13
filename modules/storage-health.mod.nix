{ config, ... }:
{
  flake.nixosModules.base = config.flake.nixosModules.storage-health;
  flake.nixosModules.storage-health = {
    services.btrfs.autoScrub.enable = true;

    services.smartd.enable = true;
  };

  flake.nixosModules.desktop = config.flake.nixosModules.storage-health-desktop;
  flake.nixosModules.storage-health-desktop = {
    services.smartd.notifications.systembus-notify.enable = true;
  };
}
