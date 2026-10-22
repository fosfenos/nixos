{
  lib,
  inputs,
  pkgs,
  ...
}:
let
  inherit (lib.lists) singleton;
in
{
  # CPU
  hardware.cpu.amd.updateMicrocode = true;
  boot.kernelParams = singleton "amd_pstate=active";

  # GPU
  # boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.kernelPackages =
    inputs.nixpkgs-kernel.legacyPackages.${pkgs.stdenv.hostPlatform.system}.linuxPackages_latest;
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
