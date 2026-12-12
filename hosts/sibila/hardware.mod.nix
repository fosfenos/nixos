{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.dns.arpa.home.sibila.SYSTEM = {
    # CPU
    hardware.cpu.intel.updateMicrocode = true;
    services.thermald.enable = true;

    # PCIE
    # Suppresses PCIe AER error spam that overwrote the TTY console.
    boot.kernelParams = singleton "pci=noaer";

    # RADIOS
    # Headless wired-only server: keep Bluetooth and Wi-Fi completely off.
    hardware.bluetooth.enable = false;
    boot.blacklistedKernelModules = [
      "ath9k"
      "bluetooth"
      "btusb"
    ];

    # KERNEL
    # Block non-root ptrace on the server.
    boot.kernel.sysctl."kernel.yama.ptrace_scope" = 2;
  };
}
