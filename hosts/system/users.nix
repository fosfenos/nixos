{ lib, config, ... }:
let
  inherit (lib.lists) optionals;
in
{
  services.accounts-daemon.enable = true;

  users.users.andi = {
    isNormalUser = true;
    description = "Andi";
    uid = 1000;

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
