{ lib, ... }:
let
  inherit (lib.lists) map singleton;
  inherit (lib.modules) mkAfter mkDefault mkIf;
  inherit (lib.strings) concatStringsSep optionalString replaceStrings;
in
{
  flake.nixosModules.base =
    { config, ... }:
    {
      secrets.wifiEnv = {
        file = ./password.env.age;
        owner = "root";
        mode = "0400";
      };

      networking.dhcpcd.enable = false;

      networking.networkmanager = {
        enable = true;

        wifi.backend = "iwd";
        dns = "systemd-resolved";

        ensureProfiles.environmentFiles = singleton config.secrets.wifiEnv.path;
        ensureProfiles.profiles.home = {
          connection.id = "home";
          connection.type = "wifi";
          connection.autoconnect-priority = 0;

          wifi.ssid = "TOTOE";
          wifi-security.key-mgmt = "wpa-psk";
          wifi-security.psk = "$WIFI_PSK";
        };

        ensureProfiles.profiles.home-5g = {
          connection.id = "home-5g";
          connection.type = "wifi";
          connection.autoconnect-priority = 10;

          wifi.ssid = "TOTOE 5G";
          wifi-security.key-mgmt = "wpa-psk";
          wifi-security.psk = "$WIFI_PSK";
        };
      };

      services.resolved = {
        enable = true;

        settings.Resolve = {
          # Fail closed: never fall back to plaintext DNS.
          DNSOverTLS = "true";
          # Route every lookup through the global servers below, not the DHCP-provided ones.
          Domains = singleton "~.";
        };
      };

      networking.nameservers = [
        "1.1.1.2#security.cloudflare-dns.com"
        "1.0.0.2#security.cloudflare-dns.com"
      ];

      networking.nftables.enable = true;

      services.zapret = {
        enable = mkDefault true;

        configureFirewall = false;

        httpSupport = true;

        params = mkDefault [
          "--dpi-desync=fake,disorder2"
          "--dpi-desync-ttl=1"
          "--dpi-desync-autottl=2"
        ];
      };

      networking.nftables.ruleset =
        mkIf config.services.zapret.enable
        <| mkAfter /* nft */ ''
          table inet zapret {
            define desync_mark = 0x40000000

            chain postrouting {
              type filter hook postrouting priority mangle;
              policy accept;

              # Skip packets already handled by zapret (mark 0x40000000).
              fib daddr type != local \
              # Not marked by zapret.
              meta mark & $desync_mark == 0 \
              tcp dport 443 \
              queue num ${toString config.services.zapret.qnum} bypass;

            ${optionalString config.services.zapret.httpSupport ''
              fib daddr type != local \
              meta mark & $desync_mark == 0 \
              tcp dport 80 \
              queue num ${toString config.services.zapret.qnum} bypass;
            ''}

            ${optionalString config.services.zapret.udpSupport ''
              fib daddr type != local \
              meta mark & $desync_mark == 0 \
              udp dport { ${
                config.services.zapret.udpPorts |> map (replaceStrings [ ":" ] [ "-" ]) |> concatStringsSep ", "
              } } \
              queue num ${toString config.services.zapret.qnum} bypass;
            ''}
            }
          }
        '';
    };
}
