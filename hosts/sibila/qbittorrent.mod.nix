{ lib, ... }:
let
  inherit (lib.lists) singleton take;
  inherit (lib.meta) getExe getExe';
  inherit (lib.modules) mkAfter;
  inherit (lib.strings) concatStringsSep fileContents splitString;
in
{
  flake.dns.arpa.home.sibila.SYSTEM =
    {
      config,
      pkgs,
      node,
      ...
    }:
    let
      natpmpRenew = pkgs.writers.writeNuBin "natpmp-renew" <| fileContents ./scripts/natpmp-renew.nu;
    in
    {
      secrets.wgConf.file = ./wg0.conf.age;

      secrets.qbittorrentPassword = {
        file = ./qbittorrent-password.age;
        owner = config.services.qbittorrent.user;
        mode = "0400";
      };

      vpnNamespaces.wg = {
        enable = true;
        wireguardConfigFile = config.secrets.wgConf.path;

        allowedIngress =
          node.A
          |> map (
            address:
            (
              address
              |> splitString "."
              |> take 3
              |> concatStringsSep "."
            )
            + ".0/24"
          );

        portMappings = singleton {
          from = config.services.qbittorrent.webuiPort;
          to = config.services.qbittorrent.webuiPort;
        };
      };

      systemd.services.qbittorrent.vpnConfinement = {
        enable = true;
        vpnNamespace = "wg";
      };

      systemd.services.qbittorrent.serviceConfig.SupplementaryGroups = singleton "media";
      systemd.services.qbittorrent.serviceConfig.UMask = "0002";
      systemd.services.qbittorrent.unitConfig.RequiresMountsFor = "/srv/external0";

      services.qbittorrent = {
        enable = true;
        webuiPort = 8080;
        profileDir = "/var/lib/qbittorrent";

        # Rewritten on every start: the flake is the only source of this file. The
        # BitTorrent port is left out, natpmp-renew sets it through the WebUI API.
        serverConfig = {
          LegalNotice.Accepted = true;

          BitTorrent.Session = {
            DefaultSavePath = "/srv/external0/downloads/completed";
            TempPath = "/srv/external0/downloads/incomplete";
            TempPathEnabled = true;
            UseCategoryPathsInManualMode = true;

            QueueingSystemEnabled = true;
            IgnoreSlowTorrentsForQueueing = false;
            MaxActiveDownloads = 2;
            MaxActiveTorrents = 102;
            MaxActiveUploads = 100;
          };

          Core.AutoDeleteAddedTorrentFile = "Never";

          Preferences.General.Locale = "en";

          WebUI = {
            Username = "andi";
            # Placeholder: the hash stays out of the store, filled in at start from agenix.
            Password_PBKDF2 = "@PASSWORD_PBKDF2@";
            LocalHostAuth = false;
            # Every name the other machines reach this one by, from its DNS node.
            ServerDomains =
              [
                config.networking.hostName
                config.networking.fqdn
              ]
              ++ node.A
              |> concatStringsSep ";";
          };
        };
      };

      # After the module installs qBittorrent.conf from serverConfig (its own ExecStartPre).
      systemd.services.qbittorrent.serviceConfig.ExecStartPre = mkAfter (
        singleton "${getExe pkgs.replace-secret} '@PASSWORD_PBKDF2@' ${config.secrets.qbittorrentPassword.path} ${config.services.qbittorrent.profileDir}/qBittorrent/config/qBittorrent.conf"
      );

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
