{
  inputs,
  lib,
  moduleLocation,
  ...
}:
let
  inherit (lib.attrsets) mapAttrs;
  inherit (lib.lists) singleton;
  inherit (lib.options) mkOption;
  inherit (lib.types) deferredModule lazyAttrsOf;

  wrap =
    { kind, class }:
    mapAttrs (
      name: module: {
        _class = class;
        _file = "${moduleLocation}#${kind}.${name}";
        key = "${moduleLocation}#${kind}.${name}";

        imports = singleton module;
      }
    );
in
{
  # Upstream sets `_class` and `_file` but no `key`, so the same stored module
  # imported twice (e.g. by two aggregates) would be merged twice.
  disabledModules = singleton "${inputs.flake-parts}/modules/nixosModules.nix";

  options.flake.nixosModules = mkOption {
    type = lazyAttrsOf deferredModule;
    default = { };
    apply = wrap {
      kind = "nixosModules";
      class = "nixos";
    };
    description = "NixOS modules, merged by name and deduplicated by `key`.";
  };

  options.flake.homeModules = mkOption {
    type = lazyAttrsOf deferredModule;
    default = { };
    apply = wrap {
      kind = "homeModules";
      class = "hjem";
    };
    description = "hjem modules (one user's $HOME), merged by name and deduplicated by `key`.";
  };
}
