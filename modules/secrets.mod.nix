{ inputs, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkAliasOptionModule mkDefault;
in
{
  flake.nixosModules.base = {
    imports = [
      (mkAliasOptionModule [ "secrets" ] [ "age" "secrets" ])
      inputs.agenix.nixosModules.age
    ];

    age.identityPaths = mkDefault <| singleton "/etc/ssh/ssh_host_ed25519_key";
  };

  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      home.packages = singleton pkgs.ragenix;
    };
}
