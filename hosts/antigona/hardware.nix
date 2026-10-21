{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
in
{
  # CPU
  hardware.cpu.amd.updateMicrocode = true;
  boot.kernelParams = singleton "amd_pstate=active";

  # GPU
  # boot.kernelPackages = pkgs.linuxPackages_latest;
  # TEMPORARY: linux 7.3.0 loses the root disk in stage 1 on this machine.
  # Revert to pkgs.linuxPackages_latest once a 7.3.x boots.
  boot.kernelPackages = pkgs.linuxPackages_7_2;
  hardware.graphics = {
    enable = true;
    enable32Bit = true;

    extraPackages = [
      pkgs.intel-media-driver
      pkgs.mesa
      pkgs.vpl-gpu-rt
      pkgs.intel-compute-runtime
    ];
  };
}
