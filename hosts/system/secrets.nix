{
  lib,
  inputs,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkAliasOptionModule mkDefault;
in
{
  imports = [
    (mkAliasOptionModule [ "secrets" ] [ "age" "secrets" ])
    inputs.agenix.nixosModules.age
  ];

  age.identityPaths = mkDefault <| singleton "/etc/ssh/ssh_host_ed25519_key";
}
