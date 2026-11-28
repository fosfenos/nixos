{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.base =
    { config, ... }:
    {
      secrets.andiPassword.file = ./andi-password.age;

      users.users.andi = {
        isNormalUser = true;
        description = "Andi";
        uid = 1000;
        hashedPasswordFile = config.secrets.andiPassword.path;

        extraGroups = singleton "wheel";
      };

      users.mutableUsers = false;
    };

  flake.nixosModules.desktop = {
    services.accounts-daemon.enable = true;
  };
}
