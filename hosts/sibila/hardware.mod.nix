{
  flake.dns.arpa.home.sibila.SYSTEM = {
    # CPU
    hardware.cpu.intel.updateMicrocode = true;
    services.thermald.enable = true;
  };
}
