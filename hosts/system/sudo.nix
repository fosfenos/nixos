{ config, lib, ... }:
let
  inherit (lib.modules) mkIf;
in
{
  security.sudo.enable = false;

  security.polkit.enable = true;

  security.polkit.extraConfig = mkIf config.desktop.enable /* js */ ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.policykit.exec") {
        return polkit.Result.AUTH_ADMIN_KEEP;
      }
    });

    polkit.addRule(function(action, subject) {
      if (action.id.indexOf("org.freedesktop.systemd1.") == 0) {
        return polkit.Result.AUTH_ADMIN_KEEP;
      }
    });
  '';
}
