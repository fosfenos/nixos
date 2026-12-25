top@{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkForce;

  sibila = config.flake.dns.arpa.home.sibila;
in
{
  HOST = sibila.FQDN;

  SSH_FORWARD = {
    port = 5030;
    address = sibila.SYSTEM.config.vpnNamespaces.wg.namespaceAddress;
  };

  NIXOS =
    { config, ... }:
    {
      secrets.slskdEnv = {
        file = ./slskd.env.age;
        owner = "root";
        mode = "0400";
      };

      vpnNamespaces.wg.portMappings = singleton {
        from = config.services.slskd.settings.web.port;
        to = config.services.slskd.settings.web.port;
      };

      systemd.services.slskd = {
        vpnConfinement = {
          enable = true;
          vpnNamespace = "wg";
        };

        restartTriggers = singleton config.secrets.slskdEnv.file;

        serviceConfig = {
          UMask = "0002";

          InaccessiblePaths = [
            "-/srv/external0/backups"
            "-/srv/external0/downloads/completed"
            "-/srv/external0/downloads/incomplete"
            "-/srv/external1"
          ];

          # EXCEPTION: upstream puts every `shares.directories` entry in `ReadOnlyPaths`,
          # which overrides `ReadWritePaths` when `completed` is both a download target and a share.
          ReadOnlyPaths = mkForce <| singleton "/srv/external0/media/music";
        };

        unitConfig.RequiresMountsFor = "/srv/external0";
      };

      services.slskd = {
        enable = true;
        # Primary group (not SupplementaryGroups): upstream enables `PrivateUsers = true`,
        # which only maps the unit's primary User and Group into the user namespace.
        group = "media";
        environmentFile = config.secrets.slskdEnv.path;

        settings = {
          directories = {
            downloads = "/srv/external0/downloads/soulseek/completed";
            incomplete = "/srv/external0/downloads/soulseek/incomplete";
          };

          shares = {
            directories = [
              "/srv/external0/media/music"
              "/srv/external0/downloads/soulseek/completed"
            ];

            filters = [
              "\\.ini$"
              "Thumbs\\.db$"
              "\\.DS_Store$"
            ];
          };

          transfers = {
            upload = {
              slots = 5;
              speed_limit = 5120;
            };

            download.slots = 10;
          };

          filters.search.request = singleton "^.{1,2}$";

          web = {
            port = top.node.SSH_FORWARD.port;
            https.disabled = true;
          };
        };
      };
    };
}
