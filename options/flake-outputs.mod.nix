{
  inputs,
  lib,
  moduleLocation,
  options,
  ...
}:
let
  inherit (lib.attrsets) hasAttr mapAttrs;
  inherit (lib.lists)
    elem
    filter
    length
    singleton
    ;
  inherit (lib.options) mkOption;
  inherit (lib.strings) concatMapStringsSep;
  inherit (lib.trivial) throwIf;
  inherit (lib.types) deferredModule lazyAttrsOf;

  wrap =
    {
      kind,
      class,
      groups,
    }:
    mapAttrs (
      name: module:
      let
        # Groups gather named modules from every file; any other name belongs to one file.
        files =
          options.flake.definitionsWithLocations
          |> filter ({ value, ... }: hasAttr name value.${kind} or { })
          |> map ({ file, ... }: file);
      in
      throwIf (!elem name groups && length files > 1)
        "`flake.${kind}.${name}` is defined by several files: ${
          concatMapStringsSep ", " (file: "`${file}`") files
        }."
        {
          _class = class;
          _file = "${moduleLocation}#${kind}.${name}";
          key = "${moduleLocation}#${kind}.${name}";

          imports = singleton module;
        }
    );
in
{
  # Upstream sets `_class` and `_file` but no `key`, so the same stored module
  # imported twice (e.g. by two groups) would be merged twice.
  disabledModules = singleton "${inputs.flake-parts}/modules/nixosModules.nix";

  options.flake.nixosModules = mkOption {
    type = lazyAttrsOf deferredModule;
    default = { };
    apply = wrap {
      kind = "nixosModules";
      class = "nixos";
      groups = [
        "base"
        "desktop"
        "server"
      ];
    };
    description = "NixOS modules: groups, merged from every file, and named modules, each defined by one file and deduplicated by `key`.";
  };

  options.flake.homeModules = mkOption {
    type = lazyAttrsOf deferredModule;
    default = { };
    apply = wrap {
      kind = "homeModules";
      class = "hjem";
      groups = [
        "cli"
        "desktop"
      ];
    };
    description = "hjem modules (one user's $HOME): groups, merged from every file, and named modules, each defined by one file and deduplicated by `key`.";
  };

  options.flake.serviceModules = mkOption {
    type = lazyAttrsOf deferredModule;
    default = { };
    apply = wrap {
      kind = "serviceModules";
      class = "service";
      groups = [ ];
    };
    description = "Modular service modules (`system.services.*`), each defined by one file and deduplicated by `key`.";
  };
}
