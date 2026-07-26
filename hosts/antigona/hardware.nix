{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
in
{
  # cpu
  hardware.cpu.amd.updateMicrocode = true;
  boot.kernelParams = singleton "amd_pstate=active";

  # gpu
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
