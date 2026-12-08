{ config, lib, ... }:
let
  inherit (lib.generators) toBazelrc;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  # The essentials of each language, the single source for every project: its
  # `.envrc` loads one with `use environment <name>` (modules/direnv.mod.nix).
  # Libraries and crates belong to the project's own manifest and lock.
  #
  # No mkShell hooks: projects linking nixpkgs libraries also need a devShell.
  perSystem =
    { pkgs, ... }:
    let
      bazelRc = config.bazel.defaultRc |> toBazelrc |> pkgs.writeText "bazelrc";
    in
    {
      packages.bazel = pkgs.buildEnv {
        name = "bazel-environment";
        paths = [
          (pkgs.writeShellScriptBin "bazel" /* bash */ ''
            exec ${getExe pkgs.bazel_9} --bazelrc=${bazelRc} "$@"
          '')
          pkgs.bazel-buildtools
        ];
      };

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
          pkgs.uv
          pkgs.ty
          pkgs.ruff
        ];

        # uv's own Pythons are prebuilt binaries that do not run on NixOS.
        nativeBuildInputs = singleton pkgs.makeWrapper;
        postBuild = /* bash */ ''
          wrapProgram $out/bin/uv \
            --set UV_PYTHON_PREFERENCE only-system \
            --set UV_PYTHON ${getExe pkgs.python3}
        '';
      };

      packages.racket = pkgs.racket;

      packages.rust = pkgs.buildEnv {
        name = "rust-environment";
        paths = [
          pkgs.cargo-deny
          pkgs.cargo-expand
          pkgs.cargo-fuzz
          pkgs.cargo-nextest

          pkgs.evcxr

          # rustc links through `cc`.
          pkgs.stdenv.cc

          pkgs.cargo
          pkgs.clippy
          pkgs.rust-analyzer
          pkgs.rustc
          pkgs.rustfmt

          pkgs.lldb
        ];

        # nixpkgs's rustc has no `rust-src` in its sysroot.
        nativeBuildInputs = singleton pkgs.makeWrapper;
        postBuild = /* bash */ ''
          wrapProgram $out/bin/cargo \
            --set CARGO_NET_GIT_FETCH_WITH_CLI true

          wrapProgram $out/bin/rust-analyzer \
            --set RUST_SRC_PATH ${pkgs.rustPlatform.rustLibSrc}
        '';
      };
    };
}
