{
  systemd.services.samba-smbd.serviceConfig.SupplementaryGroups = [ "media" ];

  services.samba = {
    enable = true;
    openFirewall = true;

    settings = {
      global = {
        "workgroup" = "WORKGROUP";
        "server string" = "sibila";
        "security" = "user";
        "map to guest" = "never";
      };

      "cloud" = {
        path = "/srv/external0/cloud";
        browseable = "yes";
        "read only" = "no";
        "valid users" = "andi";
      };
    };
  };
}
