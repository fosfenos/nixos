{ node, ... }:
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS = {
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

  PARENT.server.NIXOS = node.chrony.NIXOS;
  chrony.NIXOS.services.chrony = {
    enable = true;
    extraConfig = "makestep 1 3";
  };
}
