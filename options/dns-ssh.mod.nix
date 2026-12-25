{ lib, ... }:
let
  inherit (lib.lists) head;
  inherit (lib.options) mkOption mkSubmoduleOption;
  inherit (lib.types)
    nullOr
    port
    str
    submodule
    ;
in
{
  options.flake.dns = mkSubmoduleOption { } (
    { config, ... }:
    let
      # Reachable: the name resolves through `/etc/hosts` and its key is known.
      reachable = key: config.SYSTEM != null && (config.A != [ ] || config.AAAA != [ ]) && key != null;
    in
    {
      options.SSH_HOST_KEY = mkOption {
        type = nullOr str;
        default = null;
        description = "SSH host public key of the machine at this name.";
      };

      options.INITRD_SSH_HOST_KEY = mkOption {
        type = nullOr str;
        default = null;
        description = "SSH host public key of the initrd of the machine at this name.";
      };

      options.SSH_FORWARD = mkOption {
        type =
          nullOr
          <| submodule (
            { config, ... }:
            {
              options = {
                port = mkOption {
                  type = port;
                  description = "Remote port on the host to forward to.";
                };

                localPort = mkOption {
                  type = port;
                  default = config.port;
                  description = "Local loopback port bound on the client; defaults to `port`.";
                };

                address = mkOption {
                  type = str;
                  default = "127.0.0.1";
                  description = "Remote address reached from the host; defaults to loopback.";
                };
              };
            }
          );
        default = null;
        description = "SSH local port forwarding configuration to reach this hosted service.";
      };

      # DERIVED
      options.SSH_PORT = mkOption {
        type = nullOr port;
        readOnly = true;
        default =
          # Without `ports`, sshd listens only where `listenAddresses` says.
          if
            reachable config.SSH_HOST_KEY
            && config.SYSTEM.config.services.openssh.enable
            && config.SYSTEM.config.services.openssh.ports != [ ]
          then
            head config.SYSTEM.config.services.openssh.ports
          else
            null;
        description = "Port of the SSH server of this machine, or null if the other machines cannot reach it.";
      };

      options.INITRD_SSH_PORT = mkOption {
        type = nullOr port;
        readOnly = true;
        default =
          if reachable config.INITRD_SSH_HOST_KEY && config.SYSTEM.config.boot.initrd.network.ssh.enable then
            config.SYSTEM.config.boot.initrd.network.ssh.port
          else
            null;
        description = "Port of the initrd SSH server of this machine, or null if the other machines cannot reach it.";
      };
    }
  );
}
