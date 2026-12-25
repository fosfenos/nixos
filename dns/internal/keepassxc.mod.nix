{ lib, node, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  PARENT.desktop.NIXOS = node.NIXOS;
  NIXOS =
    { pkgs, ... }:
    {
      # KeePassXC is the Secret Service provider (`FdoSecrets` below).
      services.gnome.gnome-keyring.enable = false;

      programs.niri.settings.spawn-at-startup = singleton {
        argv = singleton <| getExe pkgs.keepassxc;
      };

      programs.niri.settings.window-rules = singleton {
        matches = singleton { app-id = "^org\\.keepassxc\\.KeePassXC$"; };
        block-out-from = "screencast";
      };
    };

  PARENT.desktop.HOME = node.HOME;
  HOME =
    { pkgs, ... }:
    {
      packages = singleton pkgs.keepassxc;

      xdg.config.files."keepassxc/keepassxc.ini" = {
        generator = (pkgs.formats.ini { }).generate "keepassxc.ini";
        value = {
          General = {
            ConfigVersion = 2;
            BackupBeforeSave = true;
            UpdateCheckMessageShown = true;
          };

          GUI = {
            CheckForUpdates = false;
            CheckForUpdatesIncludeBetas = false;
            ToolButtonStyle = 4;
          };

          Security = {
            HideTotpPreviewPanel = true;
            ClearSearch = true;
            ClearSearchTimeout = 5;
            LockDatabaseIdle = true;
            LockDatabaseIdleSeconds = 10800;
          };

          Browser.Enabled = true;

          SSHAgent.Enabled = true;

          FdoSecrets = {
            Enabled = true;
            ShowNotification = false;
            ConfirmDeleteItem = true;
            ConfirmAccessItem = true;
            UnlockBeforeSearch = true;
          };
        };
      };

      xdg.mime-apps.default-applications."application/x-keepass2" = "org.keepassxc.KeePassXC.desktop";
    };
}
