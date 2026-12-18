{ lib, self, ... }:
let
  inherit (lib.options) getChildOptions;
in
{
  flake.serviceModules.hickory-dns =
    {
      config,
      options,
      ...
    }:
    let
      inherit (lib) toFile;
      inherit (lib.attrsets)
        filterAttrs
        getAttr
        isAttrs
        mapAttrs
        ;
      inherit (lib.filesystem) dirOf;
      inherit (lib.lists)
        any
        concatMap
        elem
        filter
        isList
        last
        map
        optional
        optionals
        singleton
        toList
        unique
        ;
      inherit (lib.meta) getExe';
      inherit (lib.network) familyOf isAddressV6;
      inherit (lib.options) literalExpression mkOption;
      inherit (lib.strings) splitString toInt;
      inherit (lib.trivial) flip;
      inherit (lib.types)
        bool
        enum
        ints
        listOf
        nullOr
        package
        path
        port
        raw
        str
        submodule
        toml
        ;
      inherit (lib.types.dns) name;

      cfg = config.hickory-dns;

      cleanToml =
        value:
        if isList value then
          map cleanToml value
        else if isAttrs value then
          value |> filterAttrs (_: value: value != null) |> mapAttrs (_: cleanToml)
        else
          value;

      rawConfigFile = cfg.tomlFormat.generate "hickory-dns.toml" <| cleanToml cfg.settings;

      validatedConfigFile =
        if cfg.cacert != null then
          rawConfigFile.overrideAttrs (old: {
            buildCommand = old.buildCommand + /* bash */ ''
              export SSL_CERT_FILE="${cfg.cacert}/etc/ssl/certs/ca-bundle.crt"
              ${getExe' cfg.package "hickory-dns"} --validate --config "$out"
            '';
          })
        else
          rawConfigFile;
    in
    {
      imports = singleton self.serviceModules.base;

      options.hickory-dns = {
        package = mkOption {
          type = package;
          description = "Package to use for hickory-dns.";
        };

        tomlFormat = mkOption {
          type = raw;
          description = "TOML format generator, usually `pkgs.formats.toml { }`.";
        };

        cacert = mkOption {
          type = nullOr package;
          default = null;
          description = "CA certificate bundle used to validate the generated config at build time (`hickory-dns --validate`).";
        };

        localOnly = mkOption {
          type = bool;
          default = false;
          description = "Restrict network reachability to loopback, listen addresses, and configured upstream nameservers.";
        };

        logLevel = mkOption {
          type =
            nullOr
            <| enum [
              "debug"
              "quiet"
            ];
          default = null;
          description = "Optional hickory-dns log level flag.";
        };

        zones = mkOption {
          type = listOf raw;
          default = [ ];
          description = "DNS zones from `flake.dns` this server is the primary of.";
        };

        settings = mkOption {
          description = "Settings for hickory-dns, serialised to TOML.";
          type = submodule {
            options = {
              listen_addrs_ipv4 = mkOption {
                type = listOf str;
                default = [ ];
                description = "IPv4 addresses to listen on.";
              };

              listen_addrs_ipv6 = mkOption {
                type = listOf str;
                default = [ ];
                description = "IPv6 addresses to listen on.";
              };

              listen_port = mkOption {
                type = port;
                default = 53;
                description = "Port on which to listen (associated to all IPs).";
              };

              tls_listen_port = mkOption {
                type = nullOr port;
                default = null;
                defaultText = literalExpression "853";
                description = "Secure port to listen on.";
              };

              https_listen_port = mkOption {
                type = nullOr port;
                default = null;
                defaultText = literalExpression "443";
                description = "HTTPS port to listen on.";
              };

              quic_listen_port = mkOption {
                type = nullOr port;
                default = null;
                defaultText = literalExpression "853";
                description = "QUIC port to listen on.";
              };

              prometheus_listen_addr = mkOption {
                type = nullOr str;
                default = null;
                description = "Prometheus listen address.";
              };

              disable_tcp = mkOption {
                type = nullOr bool;
                default = null;
                defaultText = literalExpression "false";
                description = "Disable TCP protocol.";
              };

              disable_udp = mkOption {
                type = nullOr bool;
                default = null;
                defaultText = literalExpression "false";
                description = "Disable UDP protocol.";
              };

              disable_tls = mkOption {
                type = nullOr bool;
                default = null;
                defaultText = literalExpression "false";
                description = "Disable TLS protocol.";
              };

              disable_https = mkOption {
                type = nullOr bool;
                default = null;
                defaultText = literalExpression "false";
                description = "Disable HTTPS protocol.";
              };

              disable_quic = mkOption {
                type = nullOr bool;
                default = null;
                defaultText = literalExpression "false";
                description = "Disable QUIC protocol.";
              };

              disable_prometheus = mkOption {
                type = nullOr bool;
                default = null;
                defaultText = literalExpression "false";
                description = "Disable Prometheus metrics.";
              };

              tcp_request_timeout = mkOption {
                type = nullOr ints.unsigned;
                default = null;
                defaultText = literalExpression "5";
                description = "Timeout associated to a request before it is closed.";
              };

              ssl_keylog_enabled = mkOption {
                type = nullOr bool;
                default = null;
                defaultText = literalExpression "false";
                description = "Whether to respect the SSLKEYLOGFILE environment variable.";
              };

              directory = mkOption {
                type = str;
                default = dirOf config.configData."hickory-dns.toml".path;
                description = "Directory for relative zone files.";
              };

              user = mkOption {
                type = nullOr str;
                default = null;
                description = "User to run the server as.";
              };

              group = mkOption {
                type = nullOr str;
                default = null;
                description = "Group to run the server as.";
              };

              zones = mkOption {
                description = "List of zones to serve.";
                default = [ ];
                type =
                  listOf
                  <| submodule {
                    options = {
                      zone = mkOption {
                        type = str;
                        description = "Zone name, like example.com, localhost, or 0.0.127.in-addr.arpa.";
                      };

                      zone_type = mkOption {
                        type = enum [
                          "Primary"
                          "Secondary"
                          "External"
                        ];
                        description = "Zone type to serve.";
                      };

                      file = mkOption {
                        type = nullOr path;
                        default = null;
                        description = "Path to the zone file, relative to directory unless absolute.";
                      };

                      axfr_policy = mkOption {
                        type =
                          nullOr
                          <| enum [
                            "Deny"
                            "AllowAll"
                            "AllowSigned"
                          ];
                        default = null;
                        defaultText = literalExpression ''"Deny"'';
                        description = "Policy used to determine whether AXFR requests are allowed.";
                      };

                      keys = mkOption {
                        type =
                          nullOr
                          <| listOf
                          <| submodule {
                            options = {
                              key_path = mkOption {
                                type = str;
                                description = "File path to the key.";
                              };

                              algorithm = mkOption {
                                type = enum [
                                  "RSASHA256"
                                  "RSASHA512"
                                  "ECDSAP256SHA256"
                                  "ECDSAP384SHA384"
                                  "ED25519"
                                ];
                                description = "The type of key stored.";
                              };

                              signer_name = mkOption {
                                type = nullOr str;
                                default = null;
                                description = "The name to use when signing records, e.g. ns.example.com.";
                              };
                            };
                          };
                        default = null;
                        defaultText = literalExpression "[ ]";
                        description = "Keys for use by the zone.";
                      };

                      nx_proof_kind = mkOption {
                        type = nullOr toml;
                        default = null;
                        description = "The kind of non-existence proof provided by the nameserver.";
                      };

                      stores = mkOption {
                        type = nullOr toml;
                        default = null;
                        description = "Store configurations: `file` or `sqlite` on Primary/Secondary zones, `blocklist`, `forward` or `recursor` on External zones.";
                      };
                    };
                  };
              };

              tls_cert = mkOption {
                type =
                  nullOr
                  <| submodule {
                    options = {
                      path = mkOption {
                        type = str;
                        description = "Path to the PEM certificate chain.";
                      };

                      endpoint_name = mkOption {
                        type = nullOr str;
                        default = null;
                        description = "Name of the endpoint the certificate is served for.";
                      };

                      private_key = mkOption {
                        type = str;
                        description = "Path to the PEM or DER private key.";
                      };
                    };
                  };
                default = null;
                description = "Certificate to associate to TLS/HTTPS connections.";
              };

              http_endpoint = mkOption {
                type = nullOr str;
                default = null;
                defaultText = literalExpression ''"/dns-query"'';
                description = "The HTTP endpoint where the DNS-over-HTTPS server provides service.";
              };

              deny_networks = mkOption {
                type = nullOr <| listOf str;
                default = null;
                defaultText = literalExpression "[ ]";
                description = "Networks denied to access the server.";
              };

              allow_networks = mkOption {
                type = nullOr <| listOf str;
                default = null;
                defaultText = literalExpression "[ ]";
                description = "Networks allowed to access the server.";
              };

              udp_socket = mkOption {
                type =
                  nullOr
                  <| submodule {
                    options = {
                      recv_buffer_size = mkOption {
                        type = nullOr ints.unsigned;
                        default = null;
                        description = "UDP socket receive buffer size in bytes.";
                      };

                      send_buffer_size = mkOption {
                        type = nullOr ints.unsigned;
                        default = null;
                        description = "UDP socket send buffer size in bytes.";
                      };

                      sockets = mkOption {
                        type = nullOr ints.positive;
                        default = null;
                        defaultText = literalExpression "1";
                        description = "Number of UDP sockets (with `SO_REUSEPORT`) to create per listen address.";
                      };
                    };
                  };
                default = null;
                description = "UDP socket configuration options.";
              };

              tcp_socket = mkOption {
                type =
                  nullOr
                  <| submodule {
                    options = {
                      listen_backlog = mkOption {
                        type = nullOr ints.unsigned;
                        default = null;
                        defaultText = literalExpression "128";
                        description = "TCP listen backlog size.";
                      };

                      response_buffer_size = mkOption {
                        type = nullOr ints.unsigned;
                        default = null;
                        defaultText = literalExpression "32";
                        description = "Maximum number of queued DNS responses per TCP connection.";
                      };
                    };
                  };
                default = null;
                description = "TCP socket configuration options.";
              };
            };
          };
        };
      };

      config = {
        hickory-dns.settings.zones =
          cfg.zones
          |> map (zone: {
            zone = zone.FQDN |> name.render;
            file = zone.ZONE_RECORDS_RENDERED |> toFile (zone.FQDN ++ singleton "zone" |> name.render);

            zone_type = "Primary";
          });

        configData."hickory-dns.toml".source = validatedConfigFile;

        limits.syscalls = singleton "@system-service";
        limits.capabilities = optional (
          cfg.settings.listen_port < 1024 || cfg.settings.tls_cert != null
        ) "CAP_NET_BIND_SERVICE";

        files.${cfg.settings.directory} = singleton "read";

        exec.again = "always";
        exec.argv = [
          (getExe' cfg.package "hickory-dns")
          "--config"
          config.configData."hickory-dns.toml".path
        ]
        ++ optional (cfg.logLevel != null) "--${cfg.logLevel}";

        network =
          let
            stores =
              cfg.settings.zones |> concatMap (zone: if zone.stores == null then [ ] else toList zone.stores);
            hasRecursor = stores |> any (store: store.type or null == "recursor");
            nameservers = stores |> concatMap (store: store.name_servers or [ ]);
            listenAddrs = cfg.settings.listen_addrs_ipv4 ++ cfg.settings.listen_addrs_ipv6;

            configuredOrDefaultPort =
              portName:
              if cfg.settings.${portName} != null then
                cfg.settings.${portName}
              else
                toInt (getChildOptions options.hickory-dns.settings).${portName}.defaultText.text;

            # An entry for each family that has listeners.
            onActive = protocols: {
              ${if cfg.settings.listen_addrs_ipv4 != [ ] then "v4" else null} = protocols;
              ${if cfg.settings.listen_addrs_ipv6 != [ ] then "v6" else null} = protocols;
            };
          in
          {
            reach =
              if !cfg.localOnly || hasRecursor then
                [
                  "0.0.0.0/0"
                  "::/0"
                ]
              else
                [
                  "127.0.0.0/8"
                  "::1/128"
                ]
                ++ (
                  listenAddrs ++ map (getAttr "ip") nameservers
                  |> map (ip: "${ip}/${if isAddressV6 ip then "128" else "32"}")
                );

            bind =
              (
                nameservers
                |> filter (
                  nameserver:
                  nameserver.connections or [ ]
                  |> map (connection: connection.protocol.type or "udp")
                  |> (
                    protocols:
                    protocols == [ ]
                    || any (flip elem [
                      "udp"
                      "quic"
                      "h3"
                    ]) protocols
                  )
                )
                |> map ({ ip, ... }: familyOf ip)
                |> unique
                |> map (family: {
                  ${family}.udp = 0;
                })
              )
              ++ optionals hasRecursor [
                { v4.udp = 0; }
                { v6.udp = 0; }
              ]
              ++ singleton (onActive {
                tcp = cfg.settings.listen_port;
                udp = cfg.settings.listen_port;
              })
              ++ optionals (cfg.settings.tls_cert != null) [
                (onActive { tcp = configuredOrDefaultPort "tls_listen_port"; })
                (onActive { tcp = configuredOrDefaultPort "https_listen_port"; })
                (onActive { udp = configuredOrDefaultPort "quic_listen_port"; })
              ]
              ++ optional (cfg.settings.prometheus_listen_addr != null) {
                ${familyOf cfg.settings.prometheus_listen_addr}.tcp =
                  cfg.settings.prometheus_listen_addr
                  |> splitString ":"
                  |> last
                  |> toInt;
              };
          };

        systemd.service = {
          description = "Hickory Domain Name Server";
          unitConfig.Documentation = "https://hickory-dns.org/";

          after = singleton "network.target";
          wantedBy = singleton "multi-user.target";

          restartTriggers = singleton config.configData."hickory-dns.toml".source;
        };
      };
    };
}
