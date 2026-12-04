{ config, ... }:
{
  flake.nixosModules.base = config.flake.nixosModules.locale;
  flake.nixosModules.locale = {
    # Time zone.
    time.timeZone = "America/Sao_Paulo";

    # Internationalisation properties.
    i18n.defaultLocale = "en_US.UTF-8";

    i18n.extraLocaleSettings = {
      LC_ADDRESS = "pt_BR.UTF-8";
      LC_IDENTIFICATION = "pt_BR.UTF-8";
      LC_MEASUREMENT = "pt_BR.UTF-8";
      LC_MONETARY = "pt_BR.UTF-8";
      LC_NAME = "pt_BR.UTF-8";
      LC_NUMERIC = "pt_BR.UTF-8";
      LC_PAPER = "pt_BR.UTF-8";
      LC_TELEPHONE = "pt_BR.UTF-8";
      LC_TIME = "pt_BR.UTF-8";
    };
  };

  flake.nixosModules.server = config.flake.nixosModules.chrony;
  flake.nixosModules.chrony.services.chrony = {
    enable = true;
    extraConfig = "makestep 1 3";
  };
}
