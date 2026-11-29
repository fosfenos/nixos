{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.base = config.flake.nixosModules.users;
  flake.nixosModules.users =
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

  flake.nixosModules.desktop = config.flake.nixosModules.accounts-daemon;
  flake.nixosModules.accounts-daemon = {
    services.accounts-daemon.enable = true;
  };
}
