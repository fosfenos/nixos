{ node, ... }:
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS.documentation = {
    man.enable = true;

    doc.enable = false;
    info.enable = false;
    nixos.enable = false;
  };
}
