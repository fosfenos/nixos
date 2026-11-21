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
in
{
  # Upstream sets `_class` and `_file` but no `key`, so the same stored module
  # imported twice (e.g. by two aggregates) would be merged twice.
  disabledModules = singleton "${inputs.flake-parts}/modules/nixosModules.nix";

  options.flake.nixosModules = mkOption {
    type = lazyAttrsOf deferredModule;
    default = { };

    apply = mapAttrs (
      name: module: {
        _class = "nixos";
        _file = "${moduleLocation}#nixosModules.${name}";
        key = "${moduleLocation}#nixosModules.${name}";

        imports = singleton module;
      }
    );

    description = "NixOS modules, merged by name and deduplicated by `key`.";
  };
}
