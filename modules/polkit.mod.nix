{
  flake.nixosModules.base = {
    security.sudo.enable = false;

    security.polkit.enable = true;
  };

  flake.nixosModules.desktop = {
    security.polkit.extraConfig = /* js */ ''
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
  };
}
