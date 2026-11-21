{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe';
  inherit (lib.modules) mkForce;
  inherit (lib.strings) fileContents;
in
{
  flake.dns.arpa.home.sibila.SYSTEM =
    { config, pkgs, ... }:
    let
      natpmpRenew = pkgs.writers.writeNuBin "natpmp-renew" <| fileContents ./scripts/natpmp-renew.nu;
    in
    {
      secrets.wgConf.file = ./wg0.conf.age;

      vpnNamespaces.wg = {
        enable = true;
        wireguardConfigFile = config.secrets.wgConf.path;

        allowedIngress = singleton "192.168.100.0/24";

        portMappings = singleton {
          from = config.services.qbittorrent.webuiPort;
          to = config.services.qbittorrent.webuiPort;
        };
      };

      systemd.services.qbittorrent.vpnConfinement = {
        enable = true;
        vpnNamespace = "wg";
      };

      systemd.services.qbittorrent.serviceConfig.ExecStartPre = mkForce [ ];
      systemd.services.qbittorrent.serviceConfig.SupplementaryGroups = singleton "media";
      systemd.services.qbittorrent.serviceConfig.UMask = "0002";
      systemd.services.qbittorrent.unitConfig.RequiresMountsFor = "/srv/external0";

      services.qbittorrent = {
        enable = true;
        webuiPort = 8080;
        profileDir = "/var/lib/qbittorrent";
      };

      systemd.services.natpmp-renew = {
        description = "Renew the Proton VPN port forward and point qBittorrent at it";

        environment = {
          QBITTORRENT_WEBUI_PORT = toString config.services.qbittorrent.webuiPort;
          VPN_INTERFACE = "${config.systemd.services.qbittorrent.vpnConfinement.vpnNamespace}0";
        };

        path = [
          pkgs.iptables
          pkgs.libnatpmp
        ];

        serviceConfig = {
          Type = "oneshot";
          ExecStart = getExe' natpmpRenew "natpmp-renew";

          # SANDBOX
          # Only what iptables needs inside the VPN namespace.
          CapabilityBoundingSet = [
            "CAP_NET_ADMIN"
            "CAP_NET_RAW"
          ];
          NoNewPrivileges = true;

          ProtectSystem = "strict";
          ProtectHome = true;
          PrivateTmp = true;
          PrivateDevices = true;

          ProtectClock = true;
          ProtectControlGroups = true;
          ProtectHostname = true;
          ProtectKernelLogs = true;
          ProtectKernelTunables = true;

          RestrictAddressFamilies = [
            "AF_INET"
            "AF_NETLINK"
            "AF_UNIX"
          ];
          RestrictSUIDSGID = true;
          SystemCallArchitectures = "native";
          SystemCallFilter = singleton "@system-service";
        };

        vpnConfinement = {
          enable = true;
          inherit (config.systemd.services.qbittorrent.vpnConfinement) vpnNamespace;
        };
      };

      systemd.timers.natpmp-renew = {
        wantedBy = singleton "timers.target";

        timerConfig = {
          OnBootSec = "30s";
          OnUnitActiveSec = "45s";
          AccuracySec = "1s";
        };
      };
    };
}
