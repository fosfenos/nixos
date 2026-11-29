{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.attrsets) attrValues filterAttrs listToAttrs;
  inherit (lib.lists)
    concatMap
    drop
    filter
    init
    last
    length
    optional
    reverseList
    singleton
    ;
  inherit (lib.options) mkOption;
  inherit (lib.strings)
    concatStringsSep
    escape
    hasInfix
    stringLength
    ;
  inherit (lib.trivial) throwIf;
  inherit (lib.types)
    deferredModule
    listOf
    nullOr
    raw
    str
    submodule
    ;
  inherit (lib.types.dns)
    children
    hostname
    ipv4
    ipv6
    name
    rrset
    ;

  node =
    extension:
    { config, options, ... }:
    let
      # Direct children, only freeform: walking into `NIXOS` would evaluate whole systems.
      subnodes = config |> filterAttrs (name: _: !(options ? ${name})) |> attrValues;

      owner = "${config.HOSTNAME}.";
    in
    {
      imports = singleton extension;

      freeformType = children <| submodule <| node extension;

      # RECORDS
      options.A = mkOption {
        type = rrset ipv4;
        default = [ ];
        description = "IPv4 addresses of this name.";
      };

      options.AAAA = mkOption {
        type = rrset ipv6;
        default = [ ];
        description = "IPv6 addresses of this name.";
      };

      options.CNAME = mkOption {
        type = nullOr hostname;
        default = null;
        description = "Canonical name this name is an alias of, without the trailing dot.";
      };

      options.TXT = mkOption {
        type = rrset str;
        default = [ ];
        description = "Text records of this name.";
      };

      # MACHINE
      options.SYSTEM = mkOption {
        type = nullOr deferredModule;
        default = null;
        description = "NixOS module of the machine at this name. Definitions from several files merge.";
      };

      # DERIVED
      options.FQDN = mkOption {
        type = name;
        readOnly = true;
        # Drops `flake` and `dns` in front and the option's own name at the end.
        default = options.FQDN.loc |> init |> drop 2;
        description = "Root-first labels of this name.";
      };

      options.HOSTNAME = mkOption {
        type = str;
        readOnly = true;
        default = config.FQDN |> reverseList |> concatStringsSep ".";
        description = "This name rendered without the trailing dot.";
      };

      options.NIXOS = mkOption {
        type = nullOr raw;
        readOnly = true;
        default =
          if config.SYSTEM == null then
            null
          else
            inputs.nixpkgs.lib.nixosSystem {
              modules = [
                # Every machine of the tree; hosts import only what they add to it.
                inputs.self.nixosModules.base

                config.SYSTEM
                {
                  # The machine's own node, so its modules read fields instead of searching the tree.
                  _module.args.node = config;

                  networking.hostName = last config.FQDN;
                  networking.domain =
                    config.FQDN
                    |> init
                    |> reverseList
                    |> concatStringsSep ".";
                }
              ];
            };
        description = "The evaluated NixOS system of `SYSTEM`. Its modules receive this node as the `node` argument.";
      };

      options.RECORDS = mkOption {
        type = listOf str;
        readOnly = true;
        default =
          (
            map (address: "${owner} IN A ${address}") config.A
            ++ map (address: "${owner} IN AAAA ${address}") config.AAAA
            ++ optional (config.CNAME != null) "${owner} IN CNAME ${config.CNAME}."
            ++ map (
              text:
              ''${owner} IN TXT "${escape [ ''"'' "\\" ] text}"''
              |> throwIf (
                stringLength text > 255
              ) "A TXT record of `${config.HOSTNAME}` is longer than 255 bytes."
              # unbound's `local-data` wraps the record in single quotes.
              |> throwIf (hasInfix "'" text) "A TXT record of `${config.HOSTNAME}` contains a single quote."
            ) config.TXT
          )
          |> (
            records:
            throwIf (
              config.CNAME != null && length records > 1
            ) "`${config.HOSTNAME}` has a CNAME next to other records." records
          );
        description = "Zone-file lines of the records of this name.";
      };

      options.NAMES = mkOption {
        type = listOf raw;
        readOnly = true;
        default = singleton config ++ concatMap ({ NAMES, ... }: NAMES) subnodes;
        description = "This node and all its descendants.";
      };

      options.SYSTEMS = mkOption {
        type = listOf raw;
        readOnly = true;
        default = config.NAMES |> filter ({ SYSTEM, ... }: SYSTEM != null);
        description = "This node and its descendants that define a `SYSTEM`.";
      };
    };
in
{
  options.dns.node = mkOption {
    type = deferredModule;
    default = { };
    description = "Module merged into every node of `flake.dns`. Each concern declares its own fields here.";
  };

  options.flake.dns = mkOption {
    type = submodule <| node config.dns.node;
    default = { };
    description = "DNS-shaped tree of names, root label first (`sibila.home.arpa` is `arpa.home.sibila`).";
  };

  config.flake.nixosConfigurations =
    config.flake.dns.SYSTEMS
    |> map (
      { FQDN, NIXOS, ... }:
      {
        name = last FQDN;
        value = NIXOS;
      }
    )
    |> listToAttrs;
}
