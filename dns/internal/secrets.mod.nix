{
  inputs,
  lib,
  node,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkAliasOptionModule mkDefault;
in
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS = {
    imports = [
      (mkAliasOptionModule [ "secrets" ] [ "age" "secrets" ])
      inputs.agenix.nixosModules.age
    ];

    age.identityPaths = mkDefault <| singleton "/etc/ssh/ssh_host_ed25519_key";
  };

  PARENT.desktop.HOME = node.HOME;
  HOME =
    { pkgs, ... }:
    {
      packages = singleton pkgs.ragenix;
    };
}
