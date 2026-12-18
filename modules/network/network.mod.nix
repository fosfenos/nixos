top@{ lib, ... }:
let
  inherit (lib.attrsets) getAttr;
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkIf;
  inherit (lib.network) mac;
  inherit (lib.options) mkOption;
  inherit (lib.types) enum;
in
{
  flake.nixosModules.base = top.config.flake.nixosModules.network;
  flake.nixosModules.network = {
    imports = singleton top.config.flake.nixosModules.mac;

    users.users.andi.extraGroups = singleton "networkmanager";

    networking.dhcpcd.enable = false;

    networking.networkmanager = {
      enable = true;

      # `/etc/resolv.conf` is managed statically by the local Hickory resolver.
      dns = "none";
    };

    networking.nftables.enable = true;
  };

  # MAC POLICY
  flake.nixosModules.mac =
    { config, ... }:
    let
      ethernetMac = mac "${config.networking.hostName}/ethernet";
    in
    {
      options.networking.macPolicy = mkOption {
        type = enum [
          "hardware"
          "random"
          "hostname"
        ];
        default = "hostname";
        description = ''
          How interface MAC addresses are assigned:

          - `hardware`: use the permanent hardware MAC.
          - `random`: randomize per connection (or per network on iwd).
          - `hostname`: a stable locally-administered MAC deterministically derived from the hostname.
        '';
      };

      config = {
        networking.networkmanager.ethernet.macAddress = getAttr config.networking.macPolicy {
          hardware = "permanent";
          random = "random";
          hostname = ethernetMac;
        };

        networking.networkmanager.wifi.macAddress = getAttr config.networking.macPolicy {
          hardware = "permanent";
          random = "random";
          hostname = mac "${config.networking.hostName}/wifi";
        };

        # Keep stage 1 and stage 2 on the same MAC so DHCP lease renewal stays consistent.
        boot.initrd.systemd.network.networks."10-wired".linkConfig.MACAddress = mkIf (
          config.networking.macPolicy == "hostname" && config.boot.initrd.systemd.network.enable
        ) ethernetMac;

        # NetworkManager's iwd backend currently ignores `wifi.macAddress`.
        networking.wireless.iwd.settings.General.AddressRandomization =
          mkIf config.networking.wireless.iwd.enable
          <| getAttr config.networking.macPolicy {
            hardware = "disabled";
            random = "network";
            hostname = "disabled";
          };

        networking.wireless.iwd.settings.General.AddressRandomizationRange =
          mkIf config.networking.wireless.iwd.enable "full";
      };
    };

  # WIFI
  # Wired-only servers omit this module, avoiding iwd and Wi-Fi credentials on them.
  flake.nixosModules.desktop = top.config.flake.nixosModules.wifi;
  flake.nixosModules.wifi =
    { config, ... }:
    {
      imports = singleton top.config.flake.nixosModules.regdom;

      secrets.wifiEnv = {
        file = ./password.env.age;
        owner = "root";
        mode = "0400";
      };

      networking.networkmanager = {
        wifi.backend = "iwd";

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
        pkgs.curlFull
        pkgs.xh

        pkgs.dig
        pkgs.doggo
      ];
    };
}
