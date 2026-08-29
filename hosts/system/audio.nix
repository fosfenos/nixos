{ lib, config, ... }:
let
  inherit (lib.modules) mkIf;
in
{
  config = mkIf config.desktop.enable {
    security.rtkit.enable = true;

    services.pipewire = {
      enable = true;

      alsa.enable = true;
      alsa.support32Bit = true;

      pulse.enable = true;

      wireplumber.enable = true;
    };

    services.blueman.enable = true;
  };
}
