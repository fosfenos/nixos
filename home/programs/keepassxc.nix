{
  lib,
  pkgs,
  inputs,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.trivial) const flip;
  inherit (lib.attrsets) genAttrs;
  inherit (lib.meta) getExe';
  inherit (lib.modules) mkForce;
  inherit (lib.strings) toJSON;

  common = import ./web-browser/web-browser-common.nix { inherit lib inputs; };
in
{
  xdg.mimeApps.defaultApplications = flip genAttrs (const "org.keepassxc.KeePassXC.desktop") [
    "application/x-keepass2"
  ];

  home.packages = singleton pkgs.keepassxc;

  xdg.configFile."keepassxc/keepassxc.ini".text = /* ini */ ''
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
    LockDatabaseIdleSeconds=10800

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

  xdg.configFile."net.imput.helium/NativeMessagingHosts/org.keepassxc.keepassxc_browser.json".text =
    toJSON
      {
        name = "org.keepassxc.keepassxc_browser";
        description = "KeepassXC integration with native messaging support";
        type = "stdio";
        path = getExe' pkgs.keepassxc "keepassxc-proxy";
        allowed_origins = singleton "chrome-extension://${common.extensions.keepassxc-browser.id}/";
      };

  services.gnome-keyring.enable = mkForce false;
}
