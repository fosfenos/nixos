{ lib, config, ... }:
let
  inherit (lib.lists) optionals;
in
{
  services.accounts-daemon.enable = config.desktop.enable;

  secrets.andiPassword.file = ../../home/passwords/andi-password.age;

  users.users.andi = {
    isNormalUser = true;
    description = "Andi";
    uid = 1000;
    hashedPasswordFile = config.secrets.andiPassword.path;

    extraGroups = [
      "wheel"
      "networkmanager"
    ]
    ++ optionals config.desktop.enable [
      "audio"
      "video"
    ];
  };

  users.mutableUsers = false;
}
