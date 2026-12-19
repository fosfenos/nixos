top@{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.dns.arpa.home.antigona.SYSTEM =
    { config, ... }:
    let
      sibila = top.config.flake.dns.arpa.home.sibila;
      qbtPort = toString sibila.SYSTEM.config.services.qbittorrent.webuiPort;
      slskdPort = toString sibila.SYSTEM.config.services.slskd.settings.web.port;
      wgAddress = sibila.SYSTEM.config.vpnNamespaces.wg.namespaceAddress;
    in
    {
      wallpaper = "${config.home.directory}/cornucopia/pictures/wallpapers/utena2.jpg";

      # Encrypted local tunnel to sibila's qBittorrent WebUI (`ssh -N sibila-qbt`).
      home.xdg.config.files."ssh/config".value.Host."sibila-qbt" = {
        HostName = sibila.HOSTNAME;
        Port = sibila.SSH_PORT;
        User = "andi";
        IdentitiesOnly = true;
        IdentityFile = "~/.ssh/andi.pub";
        ControlMaster = false;
        ControlPersist = false;
        LocalForward = "127.0.0.1:${qbtPort} ${wgAddress}:${qbtPort}";
        RequestTTY = false;
      };

      # Encrypted local tunnel to sibila's slskd WebUI (`ssh -N sibila-slskd`).
      home.xdg.config.files."ssh/config".value.Host."sibila-slskd" = {
        HostName = sibila.HOSTNAME;
        Port = sibila.SSH_PORT;
        User = "andi";
        IdentitiesOnly = true;
        IdentityFile = "~/.ssh/andi.pub";
        ControlMaster = false;
        ControlPersist = false;
        LocalForward = "127.0.0.1:${slskdPort} ${wgAddress}:${slskdPort}";
        RequestTTY = false;
      };

      home.xdg.config.files."user-dirs.dirs".value = {
        XDG_DOCUMENTS_DIR = "${config.home.directory}/cornucopia/documents";
        XDG_MUSIC_DIR = "${config.home.directory}/cornucopia/music";
        XDG_PICTURES_DIR = "${config.home.directory}/cornucopia/pictures";
        XDG_PROJECTS_DIR = "${config.home.directory}/cornucopia/projects";
      };

      home.xdg.config.files."mame/mame.ini".value.rompath =
        "${config.home.directory}/cornucopia/games/arcade";

      home.xdg.data.files."Steam".source = "${config.home.directory}/cornucopia/games/pc/steam";

      # The links above point into a nofail bind mount; soft-order activation after
      # the mount without turning a failing data disk into a hard boot dependency.
      systemd.services."hjem-activate@andi" = {
        overrideStrategy = "asDropin";
        after = singleton "home-andi-cornucopia.mount";
      };

      # The wallpaper lives on the same nofail bind mount; watch the file so swaybg
      # starts automatically if the mount completes after graphical-session.target.
      systemd.user.paths.swaybg = {
        wantedBy = singleton "graphical-session.target";
        pathConfig.PathExists = config.wallpaper;
      };

      programs.niri.settings = {
        layout.gaps = 8;
        layout.struts = {
          left = 16;
          right = 16;
          top = 16;
          bottom = 16;
        };

        outputs."Dell Inc. DELL S2421HN D9QSF14" = {
          mode = {
            width = 1920;
            height = 1080;
            refresh = 74.973;
          };
          scale = 1.0;
        };

        outputs."PNP(HB@) HBTV-42D03FD 0x000003E9" = {
          enable = false;
          mode = {
            width = 1920;
            height = 1080;
            refresh = 60.000;
          };
          scale = 1.0;
        };
      };
    };
}
