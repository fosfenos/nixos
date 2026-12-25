{ inputs, lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  SYSTEM =
    { config, ... }:
    {
      imports = singleton inputs.vpn-confinement.nixosModules.default;

      # Loaded at boot so WireGuard stays available after module loading is locked.
      boot.kernelModules = singleton "wireguard";

      secrets.wgConf.file = ./wg0.conf.age;

      vpnNamespaces.wg = {
        enable = true;
        wireguardConfigFile = config.secrets.wgConf.path;
      };

      # Block all L3 forwarding between interfaces; confined services are reached
      # only via local SSH port forwarding, which uses host OUTPUT -> wg-br.
      networking.firewall.filterForward = true;
    };
}
