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
    attrValues
    getAttrFromPath
    hasAttrByPath
    mapAttrs
    removeAttrs
    unionOfDisjoint
    ;
  inherit (lib.dns) concatMapTree foldTree;
  inherit (lib.lists)
    concatLists
    concatMap
    drop
    filter
    foldl'
    init
    last
    length
    optional
    optionals
    range
    reverseList
    singleton
    take
    ;
  inherit (lib.modules) mkDefault mkIf;
  inherit (lib.options) getChildOptions mkOption mkSubmoduleOption;
  inherit (lib.strings)
    concatLines
    concatStringsSep
    escape
    stringLength
    ;
  inherit (lib.trivial)
    const
    isFunction
    mapNullable
    throwIf
    throwIfNot
    warnIf
    ;
  inherit (lib.types)
    addCheck
    coercedTo
    deferredModule
    ints
    lazyAttrsOf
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

  # An empty list means no records, not a single root name.
  rrsetName =
    coercedTo (
      addCheck raw (value: value != [ ] && name.check value)
      // {
        inherit (name) description;
      }
    ) singleton
    <| listOf name;

  parentBoundaryErrors =
    top.config._dnsParentWrites
    |> concatMap (
      {
        file,
        from,
        to,
      }:
      range (length to + 1) (length from)
      |> map (prefixLen: take prefixLen from)
      |> filter (prefix: (getAttrFromPath prefix self.dns).SOA != null)
      |> map (
        prefix:
        "'${file}': `PARENT` at '${name.render from}' cannot cross the SOA boundary of '${name.render prefix}'."
      )
    );

  hostErrors =
    self.dns
    |> concatMapTree (
      {
        FQDN,
        HOST,
        HOSTNAME,
        ...
      }:
      optionals (HOST != null) (
        if HOST == FQDN then
          singleton "'${HOSTNAME}': `HOST` cannot point to itself."
        else if !(hasAttrByPath HOST self.dns) then
          singleton "'${HOSTNAME}': `HOST` '${name.render HOST}' does not exist."
        else if (getAttrFromPath HOST self.dns).SYSTEM == null then
          singleton "'${HOSTNAME}': `HOST` '${name.render HOST}' does not define a `SYSTEM`."
        else
          [ ]
      )
    );

  assertParentBoundaries = throwIf (parentBoundaryErrors != [ ]) (concatLines parentBoundaryErrors);

  assertHostTargets = throwIf (hostErrors != [ ]) (concatLines hostErrors);
in
{
  options._dnsParentWrites = mkOption {
    type =
      listOf
      <| submodule {
        options = {
          file = mkOption {
            type = str;
            description = "Source file that emitted this `PARENT` write.";
          };

          from = mkOption {
            type = name;
            description = "Root-first FQDN where the file was mounted.";
          };

          to = mkOption {
            type = name;
            description = "Root-first target FQDN reached via `PARENT`.";
          };
        };
      };
    default = [ ];
    internal = true;
    description = "Upward writes emitted by `lib.dns.mount`, validated against zone `SOA` boundaries.";
  };

  options._dnsHostErrors = mkOption {
    type = listOf str;
    internal = true;
    readOnly = true;
    default = hostErrors;
    description = "Validation errors for `HOST` bindings in `flake.dns`.";
  };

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

          options.NS = mkOption {
            type = rrsetName;
            default = [ ];
            description = "Name server records of this name, as root-first label paths.";
          };

          options.PTR = mkOption {
            type = rrsetName;
            default = [ ];
            description = "Pointer records of this name, as root-first label paths.";
          };

          options.SOA = mkOption {
            type =
              nullOr
              <| submodule {
                options = {
                  mname = mkOption {
                    type = name;
                    description = "Primary nameserver of this zone.";
                  };

                  rname = mkOption {
                    type = name;
                    description = "Mailbox of the person responsible for this zone.";
                  };

                  serial = mkOption {
                    type = ints.u32;
                    description = "Zone serial number (YYYYMMDDnn).";
                  };

                  refresh = mkOption {
                    type = str;
                    description = "Time interval before the zone should be refreshed.";
                  };

                  retry = mkOption {
                    type = str;
                    description = "Time interval before a failed refresh should be retried.";
                  };

                  expire = mkOption {
                    type = str;
                    description = "Upper limit before the zone is no longer authoritative.";
                  };

                  minimum = mkOption {
                    type = str;
                    description = "Minimum / negative-cache TTL of the zone.";
                  };
                };
              };
            default = null;
            description = "Start of authority record for this zone.";
          };

          # MACHINE
          options.HOST = mkOption {
            type = nullOr name;
            default = null;
            description = "Root-first FQDN of the machine (`SYSTEM`) hosting this node; defaults `CNAME` to it and imports this node's `NIXOS` module onto it.";
          };

          config.CNAME = mkIf (config.HOST != null) (
            mkDefault (
              throwIf (config.HOST == config.FQDN) "`${config.HOSTNAME}` cannot set `HOST` to itself."
              <| throwIfNot (hasAttrByPath config.HOST self.dns) "`${config.HOSTNAME}` sets `HOST` to `${name.render config.HOST}`, which does not exist."
              <| (getAttrFromPath config.HOST self.dns).HOSTNAME
            )
          );

          options.SYSTEM = mkOption {
            type = nullOr deferredModule;
            default = null;
            apply = mapNullable (
              module:
              inputs.nixpkgs.lib.nixosSystem {
                modules = [
                  # Every machine of the tree; hosts import only what they add to it.
                  self.dns.internal.base.NIXOS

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
                ]
                ++ (
                  self.dns
                  |> concatMapTree (
                    service: optional (service.HOST == config.FQDN && service.NIXOS != null) service.NIXOS
                  )
                );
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
                optional (config.SOA != null) (
                  let
                    inherit (config) SOA;
                  in
                  "${owner} 1h IN SOA ${name.render SOA.mname} ${name.render SOA.rname} ${toString SOA.serial} ${SOA.refresh} ${SOA.retry} ${SOA.expire} ${SOA.minimum}"
                )
                ++ map (ns: "${owner} 1h IN NS ${name.render ns}") config.NS
                ++ map (address: "${owner} 1h IN A ${address}") config.A
                ++ map (address: "${owner} 1h IN AAAA ${address}") config.AAAA
                ++ optional (config.CNAME != null) "${owner} 1h IN CNAME ${config.CNAME}."
                ++ map (target: "${owner} 1h IN PTR ${name.render target}") config.PTR
                ++ map (
                  text:
                  ''${owner} 1h IN TXT "${escape [ ''"'' "\\" ] text}"''
                  |> throwIf (
                    stringLength text > 255
                  ) "A TXT record of `${config.HOSTNAME}` is longer than 255 bytes."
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

          options.ZONE_RECORDS_RENDERED = mkOption {
            type = str;
            readOnly = true;
            default =
              let
                walk =
                  currentNode:
                  currentNode.RECORDS
                  ++ (
                    currentNode._CHILDREN
                    |> attrValues
                    |> map (child: if child.SOA == null then walk child else [ ])
                    |> concatLists
                  );
              in
              walk config
              |> warnIf (
                config.SOA == null
              ) "records of zone '${name.render config.FQDN}' which does not declare an authority were evaluated"
              |> throwIf (
                config.SOA != null && config.NS == [ ]
              ) "zone '${name.render config.FQDN}' declares a SOA but no NS records."
              |> concatLines;
            description = "The BIND zone file body for this zone.";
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
        assertParentBoundaries
        <| (
          self.dns
          |> foldTree (
            node: children:
            (node |> mapAttrs (const forSystem))
            // unionOfDisjoint children {
              _CHILDREN = children;
            }
          )
        );
    };

  config.flake.nixosConfigurations =
    assertParentBoundaries
    <| assertHostTargets
    <| (
      self.dns
      |> concatMapTree (
        { FQDN, SYSTEM, ... }:
        optional (SYSTEM != null) {
          ${last FQDN} = SYSTEM;
        }
      )
      |> foldl' unionOfDisjoint { }
    );
}
