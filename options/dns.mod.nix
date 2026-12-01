{
  flake-parts-lib,
  inputs,
  lib,
  self,
  ...
}@top:
let
  inherit (flake-parts-lib) mkTransposedPerSystemModule;
  inherit (lib.attrsets)
    attrNames
    listToAttrs
    mapAttrs
    removeAttrs
    unionOfDisjoint
    ;
  inherit (lib.dns) concatMapTree foldTree;
  inherit (lib.lists)
    drop
    init
    last
    length
    optional
    reverseList
    singleton
    ;
  inherit (lib.options) getChildOptions mkOption mkSubmoduleOption;
  inherit (lib.strings)
    concatStringsSep
    escape
    hasInfix
    stringLength
    ;
  inherit (lib.trivial)
    const
    isFunction
    mapNullable
    throwIf
    ;
  inherit (lib.types)
    deferredModule
    lazyAttrsOf
    listOf
    nullOr
    raw
    str
    ;
  inherit (lib.types.dns)
    children
    hostname
    ipv4
    ipv6
    name
    rrset
    ;
in
{
  # Every other field is declared by the concern that uses it, with its own
  # `options.flake.dns = mkSubmoduleOption { } …`: the submodules merge.
  options.flake.dns =
    mkSubmoduleOption
      {
        default = { };
        description = "DNS-shaped tree of names, root label first (`sibila.home.arpa` is `arpa.home.sibila`).";
      }
      (
        { config, options, ... }:
        let
          owner = "${config.HOSTNAME}.";
        in
        {
          freeformType = children (getChildOptions top.options.flake).dns.type;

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
            apply = mapNullable (
              module:
              inputs.nixpkgs.lib.nixosSystem {
                modules = [
                  # Every machine of the tree; hosts import only what they add to it.
                  self.nixosModules.base

                  module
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
              }
            );
            description = "NixOS module of the machine at this name; definitions from several files merge. Read back, it is the evaluated system, whose modules receive this node as the `node` argument.";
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

          options._CHILDREN = mkOption {
            type = lazyAttrsOf raw;
            internal = true;
            readOnly = true;
            default = removeAttrs config <| attrNames options;
            description = "This node without its fields: only its children.";
          };
        }
      );

  imports =
    singleton
    <| mkTransposedPerSystemModule {
      name = "dnsFor";
      file = ./dns.mod.nix;
      option = mkOption {
        type = raw;
        description = "`flake.dns` with its per-system fields (functions of the `perSystem` arguments) applied.";
      };
    };

  config.perSystem =
    { config, ... }:
    let
      forSystem = value: if isFunction value then value config.allModuleArgs else value;
    in
    {
      dnsFor =
        self.dns
        |> foldTree (
          node: children:
          (node |> mapAttrs (const forSystem))
          // unionOfDisjoint children {
            _CHILDREN = children;
          }
        );
    };

  config.flake.nixosConfigurations =
    self.dns
    |> concatMapTree (
      { FQDN, SYSTEM, ... }:
      optional (SYSTEM != null) {
        name = last FQDN;
        value = SYSTEM;
      }
    )
    |> listToAttrs;
}
