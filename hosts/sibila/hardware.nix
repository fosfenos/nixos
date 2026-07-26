{ pkgs, ... }:
{
  # cpu
  hardware.cpu.intel.updateMicrocode = true;
  services.thermald.enable = true;

  # gpu
  hardware.graphics = {
    enable = true;

    extraPackages = [
      pkgs.intel-media-driver
      pkgs.mesa
    ];
  };
}
