{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib.lists) singleton;
in
{
  secrets.wgConf.file = ./wg0.conf.age;

  vpnNamespaces.wg = {
    enable = true;
    wireguardConfigFile = config.secrets.wgConf.path;

    accessibleFrom = singleton "192.168.100.0/24";

    portMappings = singleton {
      from = 8080;
      to = 8080;
    };
  };

  systemd.services.qbittorrent.vpnConfinement = {
    enable = true;
    vpnNamespace = "wg";
  };

  systemd.services.qbittorrent.serviceConfig.ExecStartPre = lib.mkForce [ ];
  systemd.services.qbittorrent.serviceConfig.SupplementaryGroups = singleton "media";

  services.qbittorrent = {
    enable = true;
    webuiPort = 8080;
    profileDir = "/var/lib/qbittorrent";
  };

  systemd.services.natpmp-init-table = {
    description = "Create nftables table for qBittorrent port foward";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = [
        "${pkgs.nftables}/bin/nft add table inet qbt_pf"
        "${pkgs.nftables}/bin/nft add chain inet qbt_pf input '{ type filter hook input priority 0 ; }'"
      ];
    };
    vpnConfinement = {
      enable = true;
      vpnNamespace = "wg";
    };
  };

  systemd.services.natpmp-renew = {
    after = singleton "natpmp-init-table.service";
    requires = singleton "natpmp-init-table.service";
    path = [
      pkgs.libnatpmp
      pkgs.nftables
    ];
    serviceConfig.RuntimeDirectory = "qbittorrent-natpmp";
    serviceConfig.ExecStart = "${pkgs.writers.writeNuBin "natpmp-renew" (builtins.readFile ./scripts/natpmp-renew.nu)}/bin/natpmp-renew";
    vpnConfinement = {
      enable = true;
      vpnNamespace = "wg";
    };
  };

  systemd.timers.natpmp-renew = {
    wantedBy = singleton "timers.target";
    timerConfig.OnBootSec = "30s";
    timerConfig.OnUnitActiveSec = "45s";
  };
}
