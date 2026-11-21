{
  flake.dns.arpa.home.antigona.SYSTEM =
    { pkgs, ... }:
    {
      boot.kernelPackages = pkgs.linuxPackages_latest;
      hardware.enableRedistributableFirmware = true;
      services.fwupd.enable = true;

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
