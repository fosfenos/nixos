{ lib, pkgs, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
in
{
  xdg.mimeApps.defaultApplications = flip genAttrs (const "org.keepassxc.KeePassXC.desktop") [
    "application/x-keepass2"
  ];

  home.packages = singleton pkgs.keepassxc;

  xdg.configFile."keepassxc/keepassxc.ini".text = ''
    [General]
    ConfigVersion=2
    BackupBeforeSave=true
    UpdateCheckMessageShown=true

    [GUI]
    CheckForUpdates=false
    CheckForUpdatesIncludeBetas=false
    ToolButtonStyle=4

    [Security]
    HideTotpPreviewPanel=true
    ClearSearch=true
    ClearSearchTimeout=5
    LockDatabaseIdle=true
    LockDatabaseIdleSeconds=3600

    [Browser]
    Enabled=true

    [SSHAgent]
    Enabled=true

    [FdoSecrets]
    Enabled=true
    ShowNotification=false
    ConfirmDeleteItem=true
    ConfirmAccessItem=true
    UnlockBeforeSearch=true
  '';
}
