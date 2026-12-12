{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.modules) mkIf;
  inherit (lib.options) mkOption mkSubmoduleOption;
  inherit (lib.trivial) const importTOML;
  inherit (lib.types)
    anything
    attrsOf
    functionTo
    nullOr
    path
    submodule
    ;

  clippyConfig = {
    avoid-breaking-exported-api = false;

    allowed-idents-below-min-chars = [
      "x"
      "y"
      "z"
      "r"
      "g"
      "b"
      "c"
      "s"
      "n"
    ];

    allowed-wildcard-imports = singleton "super";
  };

  rustfmtConfig = {
    edition = throw "This needs to be overridden";

    group_imports = "StdExternalCrate";
    hex_literal_case = "Upper";
    imports_granularity = "Crate";
    imports_layout = "Vertical";
    match_block_trailing_comma = true;
    max_width = 100;
    newline_style = "Unix";
    use_field_init_shorthand = true;
    use_try_shorthand = true;
  };

  taploConfig = {
    formatting = {
      align_entries = true;
      column_width = 100;
      compact_arrays = false;
      reorder_inline_tables = true;
      reorder_keys = true;
    };

    rule = singleton {
      include = singleton "**/Cargo.toml";
      keys = singleton "package";

      formatting.reorder_keys = false;
    };
  };
in
{
  options.flake.dns = mkSubmoduleOption { } (
    { config, options, ... }:
    let
      inherit (importTOML <| config.RUST.source + "/Cargo.toml") package;

      clippyConfigDirFor =
        pkgs:
        pkgs.linkFarm "clippy-configuration" {
          "clippy.toml" = pkgs.writers.writeTOML "clippy.toml" clippyConfig;
        };

      rustfmtConfigFor =
        pkgs: pkgs.writers.writeTOML "rustfmt.toml" <| rustfmtConfig // { inherit (package) edition; };

      taploConfigFor = pkgs: pkgs.writers.writeTOML "taplo.toml" taploConfig;

      buildCrate =
        { pkgs, ... }:
        extra:
        (pkgs.rustPlatform.buildRustPackage (
          {
            pname = package.name;
            inherit (package) version;

            src = config.RUST.source;
            cargoLock.lockFile = config.RUST.source + "/Cargo.lock";
          }
          // extra
        )).overrideAttrs
          config.RUST.overrideAttrs;
    in
    {
      options.RUST = mkOption {
        type =
          nullOr
          <| submodule {
            options.source = mkOption {
              type = path;
              description = "Path to the Rust crate directory.";
            };

            options.overrideAttrs = mkOption {
              type = functionTo <| attrsOf anything;
              default = const { };
              description = "overrideAttrs function applied to the root crate derivation.";
            };
          };
        default = null;
        description = "Rust crate configuration for this node.";
      };

      config = mkIf (options.RUST.value != null) {
        PACKAGE = args: buildCrate args { doCheck = false; };

        debug.PACKAGE =
          args:
          buildCrate args {
            buildType = "debug";
            doCheck = false;
          };

        rustfmt.PACKAGE =
          { pkgs, ... }:
          pkgs.writeShellScriptBin "rustfmt" /* bash */ ''
            exec ${getExe pkgs.rustfmt} --config-path ${rustfmtConfigFor pkgs} "$@"
          '';

        SHELL =
          { pkgs, ... }@args:
          pkgs.mkShell {
            packages = [
              pkgs.cargo
              pkgs.cargo-nextest
              pkgs.clippy
              pkgs.rust-analyzer
              pkgs.rustc
              (config.rustfmt.PACKAGE args)
            ];

            env.CLIPPY_CONF_DIR = clippyConfigDirFor pkgs;
            env.RUSTFMT = getExe <| config.rustfmt.PACKAGE args;
            env.TAPLO_CONFIG = taploConfigFor pkgs;
          };

        check.package.CHECK = config.PACKAGE;

        check.test.CHECK =
          args:
          buildCrate args {
            doCheck = true;
            useNextest = true;
          };

        check.clippy.CHECK =
          { pkgs, ... }@args:
          buildCrate args {
            nativeBuildInputs = singleton pkgs.clippy;
            doCheck = false;
            env.CLIPPY_CONF_DIR = clippyConfigDirFor pkgs;
            buildPhase = /* bash */ ''
              runHook preBuild
              cargo clippy --offline --all-targets -- --deny warnings
              runHook postBuild
            '';
            installPhase = /* bash */ ''
              touch "$out"
            '';
          };

        check.fmt.CHECK =
          { pkgs, ... }@args:
          pkgs.runCommand "check.${config.check.fmt.HOSTNAME}"
            {
              nativeBuildInputs = [
                pkgs.cargo
                (config.rustfmt.PACKAGE args)
              ];

              env.RUSTFMT = getExe <| config.rustfmt.PACKAGE args;
            }
            /* bash */ ''
              cd ${config.RUST.source}
              cargo fmt --check
              touch "$out"
            '';

        check.toml-fmt.CHECK =
          { pkgs, ... }:
          pkgs.runCommand "check.${config.check.toml-fmt.HOSTNAME}" { } /* bash */ ''
            cd ${config.RUST.source}
            ${getExe pkgs.taplo} format --check --config ${taploConfigFor pkgs}
            touch "$out"
          '';
      };
    }
  );
}
