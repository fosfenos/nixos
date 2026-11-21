{
  flake.dns.arpa.home.sibila.SYSTEM = {
    zramSwap.enable = true;

    powerManagement.cpuFreqGovernor = "schedutil";

    systemd.targets.sleep.enable = false;
    systemd.targets.suspend.enable = false;
    systemd.targets.hibernate.enable = false;
    systemd.targets.hybrid-sleep.enable = false;

    services.logind.settings.Login = {
      HandleLidSwitch = "ignore";
      HandleLidSwitchExternalPower = "ignore";
      HandleLidSwitchDocked = "ignore";
    };

    networking.networkmanager.wifi.powersave = false;
  };
}
