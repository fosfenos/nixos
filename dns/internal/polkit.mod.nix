{ node, ... }:
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS = {
    security.sudo.enable = false;

    security.polkit.enable = true;
  };

  PARENT.desktop.NIXOS = node.auth-keep.NIXOS;
  auth-keep.NIXOS = {
    security.polkit.extraConfig = /* js */ ''
      polkit.addRule(function(action, subject) {
        if (!subject.isInGroup("wheel") || !subject.local || !subject.active) {
          return;
        }

        if (action.id == "org.freedesktop.policykit.exec") {
          return polkit.Result.AUTH_ADMIN_KEEP;
        }

        if (action.id.indexOf("org.freedesktop.systemd1.") == 0) {
          return polkit.Result.AUTH_ADMIN_KEEP;
        }
      });
    '';
  };
}
