{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe getExe';
  inherit (lib.modules) mkAfter mkForce;
  inherit (lib.strings) concatStringsSep fileContents;
in
{
  flake.dns.arpa.home.sibila.SYSTEM =
    {
      config,
      pkgs,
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

        portMappings = singleton {
          from = config.services.qbittorrent.webuiPort;
          to = config.services.qbittorrent.webuiPort;
        };
      };

      # Block all L3 forwarding between interfaces; the WebUI is reached only via
      # local SSH port forwarding (`ssh -N sibila-qbt`), which uses host OUTPUT -> wg-br.
      networking.firewall.filterForward = true;

      systemd.services.qbittorrent.vpnConfinement = {
        enable = true;
        vpnNamespace = "wg";
      };

      systemd.services.qbittorrent.serviceConfig = {
        SupplementaryGroups = singleton "media";
        UMask = "0002";

        # EXCEPTION: nixpkgs's qbittorrent module sets ProtectSystem="full" and
        # PrivateTmp=false without mkDefault; tighten them for an internet-facing daemon.
        ProtectSystem = mkForce "strict";
        PrivateTmp = mkForce true;
        ReadWritePaths = [
          config.services.qbittorrent.profileDir
          "/srv/external0/downloads"
        ];
        NoExecPaths = "/";
        ExecPaths = singleton "/nix/store";
      };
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
            # Quoted because QSettings treats an unquoted `;` as an INI comment.
            ServerDomains =
              [
                "localhost"
                "127.0.0.1"
                config.networking.hostName
                config.networking.fqdn
              ]
              |> concatStringsSep ";"
              |> (domains: ''"${domains}"'');
          };
        };
      };

      # After the module installs qBittorrent.conf from serverConfig (its own ExecStartPre).
      systemd.services.qbittorrent.serviceConfig.ExecStartPre =
        mkAfter
        <| singleton "${getExe pkgs.replace-secret} '@PASSWORD_PBKDF2@' ${config.secrets.qbittorrentPassword.path} ${config.services.qbittorrent.profileDir}/qBittorrent/config/qBittorrent.conf";

      systemd.services.qbittorrent.restartTriggers = singleton config.secrets.qbittorrentPassword.file;

      systemd.services.natpmp-renew = {
        description = "Renew the Proton VPN port forward and point qBittorrent at it";

        after = singleton "qbittorrent.service";
        requisite = singleton "qbittorrent.service";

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
        wantedBy = singleton "qbittorrent.service";
        partOf = singleton "qbittorrent.service";
        after = singleton "qbittorrent.service";

        timerConfig = {
          OnActiveSec = "15s";
          OnUnitInactiveSec = "45s";
          AccuracySec = "1s";
        };
      };
    };
}
