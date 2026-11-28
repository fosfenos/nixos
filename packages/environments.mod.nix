{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe getExe';
in
{
  # No mkShell hooks: projects linking nixpkgs libraries also need a devShell.
  perSystem =
    { config, pkgs, ... }:
    {
      packages.clang = pkgs.buildEnv {
        name = "clang-environment";
        paths = [
          pkgs.clang
          pkgs.clang-tools
          pkgs.lld
          pkgs.cmake-language-server
        ];
      };

      packages.haskell = pkgs.buildEnv {
        name = "haskell-environment";
        paths = [
          pkgs.ghc
          pkgs.cabal-install
          pkgs.hlint
          pkgs.ghcid
          pkgs.haskell-language-server
          pkgs.fourmolu
        ];
      };

      packages.lua = pkgs.buildEnv {
        name = "lua-environment";
        paths = [
          pkgs.lua
          pkgs.lua-language-server
        ];
      };

      packages.python = pkgs.buildEnv {
        name = "python-environment";
        paths = [
          pkgs.python3
          pkgs.basedpyright
        ];
      };

      packages.racket = pkgs.racket;

      # Any language. bazelisk runs the Bazel version of the project's `.bazelversion`.
      packages.bazel =
        let
          # Bazel itself and what it downloads (rules_rust's rustc, cargo-bazel) are
          # prebuilt ELF binaries that expect /lib64/ld-linux-x86-64.so.2. A private
          # FHS namespace provides it only to Bazel.
          env = pkgs.buildFHSEnv {
            name = "bazel-fhs";
            # bazelisk is run by its store path.
            targetPkgs = _: [
              # Tools reached through the fixed PATH of `--incompatible_strict_action_env`.
              pkgs.stdenv.cc

              # cc_configure picks lld when `cc` accepts it, gold otherwise; rustc
              # warns that gold is deprecated.
              pkgs.lld

              # The JDK embedded in Bazel links against it.
              pkgs.zlib
            ];
            runScript = pkgs.writeShellScript "bazel-fhs-exec" ''exec "$@"'';

            # The Bazel server outlives each client call, so it must not die with it.
            dieWithParent = false;
          };
        in
        pkgs.writeShellScriptBin "bazel" /* bash */ ''
          # cc_configure reruns when CC changes, so a new compiler invalidates the
          # cached toolchain instead of hiding behind /usr/bin/cc.
          export CC=${getExe' pkgs.stdenv.cc "cc"}

          exec ${getExe env} ${getExe' pkgs.bazelisk "bazelisk"} "$@"
        '';

      # Editor tooling without a compiler: Bazel projects build with the toolchain
      # rules_rust pins in MODULE.bazel (with the `bazel` environment), so no second
      # rustc is on PATH.
      packages.rust-analyzer =
        let
          # The proc-macro server of rules_rust's sysroot is a prebuilt ELF binary
          # that expects /lib64/ld-linux-x86-64.so.2; rust-analyzer starts it.
          env = pkgs.buildFHSEnv {
            name = "rust-analyzer-fhs";
            # rust-analyzer is run by its store path.
            targetPkgs = _: singleton pkgs.stdenv.cc;
            runScript = pkgs.writeShellScript "rust-analyzer-fhs-exec" ''exec "$@"'';

            # Dies with the editor that started it.
            dieWithParent = true;
          };
        in
        pkgs.buildEnv {
          name = "rust-analyzer-environment";
          paths = [
            (pkgs.writeShellScriptBin "rust-analyzer" /* bash */ ''
              # Sysroot of Cargo projects; a rust-project.json names its own.
              export RUST_SRC_PATH=${pkgs.rustPlatform.rustLibSrc}

              exec ${getExe env} ${getExe pkgs.rust-analyzer} "$@"
            '')

            # apheleia formats on save with the `rustfmt` on PATH.
            pkgs.rustfmt

            pkgs.lldb
          ];
        };

      # Cargo projects: third-party code and tools that only work with Cargo.
      packages.rust = pkgs.buildEnv {
        name = "rust-environment";
        paths = [
          config.packages.rust-analyzer

          # rustc links through `cc`.
          pkgs.stdenv.cc

          pkgs.cargo
          pkgs.rustc
          pkgs.clippy

          pkgs.cargo-nextest
          pkgs.cargo-expand
          pkgs.cargo-fuzz
          pkgs.cargo-deny
          pkgs.evcxr
        ];
      };
    };
}
