{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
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

  systemd.services.powertop-autotune = {
    description = "Aplica otimizações de energia do powertop no boot";
    wantedBy = singleton "multi-user.target";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${getExe pkgs.powertop} --auto-tune";
    };
  };
}
