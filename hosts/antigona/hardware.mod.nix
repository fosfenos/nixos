{
  flake.dns.arpa.home.antigona.SYSTEM =
    { pkgs, ... }:
    {
      boot.kernelPackages = pkgs.linuxPackages_latest;
      hardware.enableRedistributableFirmware = true;
      services.fwupd.enable = true;

      # WIFI
      # mt7921u power save adds idle latency spikes on this USB adapter.
      networking.wireless.iwd.settings.DriverQuirks.PowerSaveDisable = "mt7921u";

      # CPU
      hardware.cpu.amd.updateMicrocode = true;
      boot.kernelParams = [
        "amd_pstate=active"
        "xe.enable_psr=0"
      ];

      # GPU
      hardware.graphics = {
        enable = true;
        enable32Bit = true;

        extraPackages = [
          pkgs.intel-media-driver
          pkgs.vpl-gpu-rt
        ];
      };
    };
}
