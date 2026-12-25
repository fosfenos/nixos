top@{ lib, ... }:
let
  inherit (lib.attrsets)
    attrValues
    filterAttrs
    intersectAttrs
    unionOfDisjoint
    ;
  inherit (lib.dns) foldTree;
  inherit (lib.lists) optional reverseList singleton;
  inherit (lib.modules) mkIf;
  inherit (lib.options) mkOption mkSubmoduleOption;
  inherit (lib.strings) concatLines concatStringsSep;
  inherit (lib.trivial) const throwIf;
  inherit (lib.types)
    attrsOf
    functionTo
    nullOr
    package
    ;
in
{
  # Each field takes the `perSystem` arguments; `dnsFor.<system>` holds them applied.
  options.flake.dns = mkSubmoduleOption { } (
    { config, options, ... }:
    {
      options.PACKAGE = mkOption {
        type = functionTo package;
        default = { pkgs, ... }: pkgs.emptyDirectory;
        description = "Package built for this node: `nix build` and `nix run` of `.#dns.<labels>`.";
      };

      options.SHELL = mkOption {
        type = functionTo package;
        # `nix develop` needs a bash builder, which `emptyDirectory` lacks.
        default = { pkgs, ... }: pkgs.mkShell { };
        description = "Development shell for this node: `nix develop .#dns.<labels>`.";
      };

      options.CHECK = mkOption {
        type = nullOr <| functionTo <| nullOr package;
        default = null;
        description = "Check for this node, built by `nix flake check` with those of every other node.";
      };

      options.ACTIONS = mkOption {
        type = functionTo <| attrsOf package;
        default = const { };
        description = "Per-system action packages exposed as children of this node in `packages.dns` without becoming DNS children.";
      };

      # Every machine's toplevel, on its own platform only. `options`, not `config`,
      # so testing whether a node defines a machine does not force its own attribute set.
      config.CHECK = mkIf (options.SYSTEM.value != null) (
        { pkgs, ... }:
        if config.SYSTEM.pkgs.stdenv.hostPlatform.system == pkgs.stdenv.hostPlatform.system then
          config.SYSTEM.config.system.build.toplevel
        else
          null
      );
    }
  );

  config.perSystem =
    { config, pkgs, ... }:
    let
      # Buildable like the derivation, browsable like the node.
      mkNode =
        children: derivation:
        derivation
        |> intersectAttrs {
          drvPath = { };
          meta = { };
          name = { };
          outPath = { };
          outputName = { };
          type = { };
        }
        |> unionOfDisjoint (
          unionOfDisjoint children {
            _CHILDREN = children;
          }
        );
    in
    {
      packages.dns =
        config.dnsFor
        |> foldTree (node: children: node.PACKAGE |> mkNode (unionOfDisjoint children node.ACTIONS));

      devShells.dns = config.dnsFor |> foldTree (node: children: node.SHELL |> mkNode children);

      # Each node's check depends on those of all its descendants; nodes with no checks are omitted.
      checks.dns =
        let
          check =
            config.dnsFor
            |> foldTree (
              node: children:
              let
                active = filterAttrs (_: child: child != null) children;
                drvs = optional (node.CHECK != null) node.CHECK ++ attrValues active;
              in
              if drvs == [ ] then
                null
              else if active == { } then
                node.CHECK |> mkNode active
              else
                drvs
                |> pkgs.linkFarmFromDrvs (singleton "check" ++ reverseList node.FQDN |> concatStringsSep ".")
                |> mkNode active
            );
        in
        throwIf (top.config._dnsHostErrors != [ ]) (concatLines top.config._dnsHostErrors)
        <| (if check == null then pkgs.emptyDirectory else check);
    };
}
