{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      security.rtkit.enable = true;

      services.pipewire = {
        enable = true;

        alsa.enable = true;
        alsa.support32Bit = true;

        pulse.enable = true;

        wireplumber.enable = true;
      };

      services.blueman.enable = true;

      environment.systemPackages = singleton pkgs.pwvucontrol;
    };
}
