{
  flake.nixosModules.sibila = {
    # CPU
    hardware.cpu.intel.updateMicrocode = true;
    services.thermald.enable = true;
  };
}
