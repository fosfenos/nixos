{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkForce;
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
}
