{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.options) mkOption mkSubmoduleOption;
  inherit (lib.trivial) mapNullable;
  inherit (lib.types) deferredModule nullOr;

  mkModuleOption =
    {
      class,
      field,
      hostname,
      description,
    }:
    mkOption {
      type = nullOr deferredModule;
      default = null;
      apply = mapNullable (module: {
        _class = class;
        _file = "${hostname}#${field}";
        key = "${hostname}#${field}";

        imports = singleton module;
      });
      inherit description;
    };
in
{
  options.flake.dns = mkSubmoduleOption { } (
    { config, ... }:
    {
      options.NIXOS = mkModuleOption {
        class = "nixos";
        field = "NIXOS";
        hostname = config.HOSTNAME;
        description = "NixOS module attached to this node, deduplicated by its FQDN.";
      };

      options.HOME = mkModuleOption {
        class = "hjem";
        field = "HOME";
        hostname = config.HOSTNAME;
        description = "hjem module attached to this node, deduplicated by its FQDN.";
      };

      options.SERVICE = mkModuleOption {
        class = "service";
        field = "SERVICE";
        hostname = config.HOSTNAME;
        description = "Modular service module (`system.services.*`) attached to this node, deduplicated by its FQDN.";
      };
    }
  );
}
