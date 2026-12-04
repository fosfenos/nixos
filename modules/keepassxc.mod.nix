{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.keepassxc;
  flake.nixosModules.keepassxc =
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

  flake.homeModules.desktop = config.flake.homeModules.keepassxc;
  flake.homeModules.keepassxc =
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
