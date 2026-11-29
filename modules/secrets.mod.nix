{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkAliasOptionModule mkDefault;
in
{
  flake.nixosModules.base = config.flake.nixosModules.secrets;
  flake.nixosModules.secrets = {
    imports = [
      (mkAliasOptionModule [ "secrets" ] [ "age" "secrets" ])
      inputs.agenix.nixosModules.age
    ];

    age.identityPaths = mkDefault <| singleton "/etc/ssh/ssh_host_ed25519_key";
  };

  flake.homeModules.desktop = config.flake.homeModules.secrets;
  flake.homeModules.secrets =
    { pkgs, ... }:
    {
      packages = singleton pkgs.ragenix;
    };
}
