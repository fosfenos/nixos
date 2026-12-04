{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.dns.arpa.home.sibila.SYSTEM = {
    zramSwap.enable = true;

    powerManagement.cpuFreqGovernor = "schedutil";

    # Headless: i915 (loaded in the initrd) never brings up the panel, so it stays without power from stage 1 on.
    boot.kernelParams = singleton "video=eDP-1:d";

    systemd.targets.sleep.enable = false;
    systemd.targets.suspend.enable = false;
    systemd.targets.hibernate.enable = false;
    systemd.targets.hybrid-sleep.enable = false;

    services.logind.settings.Login = {
      HandleLidSwitch = "ignore";
      HandleLidSwitchExternalPower = "ignore";
      HandleLidSwitchDocked = "ignore";
    };

    # `iwd` ignores NetworkManager's `wifi.powersave`; disable power save directly for the Wi-Fi driver.
    networking.wireless.iwd.settings.DriverQuirks.PowerSaveDisable = "ath9k";
  };
}
