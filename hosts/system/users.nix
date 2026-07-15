{ ... }:
{
  services.accounts-daemon.enable = true;

  users.users.andi = {
    isNormalUser = true;
    description = "Andi";
    extraGroups = [
      "networkmanager"
      "wheel"
      "audio"
      "video"
    ];
  };

  users.mutableUsers = false;
}
