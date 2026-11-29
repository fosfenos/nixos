top@{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkForce;
in
{
  flake.nixosModules.base = top.config.flake.nixosModules.network;
  flake.nixosModules.network =
    { config, ... }:
    {
      imports = singleton top.config.flake.nixosModules.regdom;

      secrets.wifiEnv = {
        file = ./password.env.age;
        owner = "root";
        mode = "0400";
      };

      users.users.andi.extraGroups = singleton "networkmanager";

      networking.dhcpcd.enable = false;

      networking.networkmanager = {
        enable = true;

        wifi.backend = "iwd";

        # EXCEPTION: overrides resolved.nix's "systemd-resolved" so DHCP-provided
        # DNS never reaches resolved; every lookup goes through the global DoT servers.
        dns = mkForce "none";

        ensureProfiles.environmentFiles = singleton config.secrets.wifiEnv.path;
        ensureProfiles.profiles.home = {
          connection.id = "home";
          connection.type = "wifi";
          connection.autoconnect-priority = 0;

          wifi.ssid = "totoe";
          wifi-security.key-mgmt = "wpa-psk";
          wifi-security.psk = "$WIFI_PSK";
        };

        ensureProfiles.profiles.home-5g = {
          connection.id = "home-5g";
          connection.type = "wifi";
          connection.autoconnect-priority = 10;

          wifi.ssid = "totoe-5G";
          wifi-security.key-mgmt = "wpa-psk";
          wifi-security.psk = "$WIFI_PSK";
        };
      };

      systemd.services.NetworkManager-ensure-profiles.restartTriggers = singleton config.secrets.wifiEnv.file;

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
    };

  # REGULATORY DOMAIN
  # Kept apart from `base` so the rescue image can share it without importing any host.
  flake.nixosModules.regdom = {
    hardware.wirelessRegulatoryDatabase = true;

    # Without the country, 5 GHz channels stay disabled.
    boot.extraModprobeConfig = /* modprobe */ ''
      options cfg80211 ieee80211_regdom="BR"
    '';
  };

  # TOOLS
  flake.homeModules.desktop = top.config.flake.homeModules.network;
  flake.homeModules.network =
    { pkgs, ... }:
    {
      packages = [
        (pkgs.curl.override {
          gnutlsSupport = false;
          opensslSupport = true;
          rustlsSupport = false;

          brotliSupport = true;
          zlibSupport = true;
          zstdSupport = true;

          c-aresSupport = true;

          http2Support = true;
          http3Support = true;

          gsaslSupport = true;

          idnSupport = true;
          ldapSupport = true;
          pslSupport = true;
          scpSupport = true;
          websocketSupport = true;
        })

        (pkgs.xh.override {
          withNativeTls = false;
        })

        pkgs.dig
        pkgs.doggo
        pkgs.inetutils
      ];
    };
}
