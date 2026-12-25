{ node, ... }:
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS = {
    services.btrfs.autoScrub.enable = true;

    services.smartd.enable = true;
  };

  PARENT.desktop.NIXOS = node.desktop.NIXOS;
  desktop.NIXOS = {
    services.smartd.notifications.systembus-notify.enable = true;
  };
}
