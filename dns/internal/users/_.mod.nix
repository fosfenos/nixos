{ lib, node, ... }:
let
  inherit (lib.lists) singleton;
in
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS =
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

  PARENT.desktop.NIXOS = node.accounts-daemon.NIXOS;
  accounts-daemon.NIXOS = {
    services.accounts-daemon.enable = true;
  };
}
