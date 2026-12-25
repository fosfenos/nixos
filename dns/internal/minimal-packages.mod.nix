{ node, ... }:
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS = {
    environment.defaultPackages = [ ];
    environment.stub-ld.enable = false;

    programs.nano.enable = false;
  };
}
