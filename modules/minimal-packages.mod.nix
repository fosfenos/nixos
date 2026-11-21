{
  flake.nixosModules.base = {
    environment.defaultPackages = [ ];
    environment.stub-ld.enable = false;
  };
}
