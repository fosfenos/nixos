{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  # Per-language toolchains as plain packages (`nix shell .#rust`, or
  # `use environment rust` in a project's .envrc). They share the system's
  # nixpkgs pin. A single package needs no buildEnv. Projects that link
  # against nixpkgs libraries need mkShell hooks and keep a devShell in their
  # own flake.
  perSystem =
    { pkgs, ... }:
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

      packages.rust = pkgs.buildEnv {
        name = "rust-environment";
        paths = [
          # rustc links through `cc`; mkShell used to provide it via stdenv.
          pkgs.stdenv.cc

          pkgs.cargo
          pkgs.rustc
          pkgs.clippy
          pkgs.rustfmt
          pkgs.rust-analyzer
          pkgs.lldb
          pkgs.cargo-nextest
          pkgs.cargo-expand
          pkgs.cargo-fuzz
          pkgs.cargo-deny
          pkgs.evcxr
        ];

        # buildEnv cannot export variables; rust-analyzer needs the std source.
        nativeBuildInputs = singleton pkgs.makeWrapper;
        postBuild = /* bash */ ''
          wrapProgram $out/bin/rust-analyzer \
            --set RUST_SRC_PATH ${pkgs.rustPlatform.rustLibSrc}
        '';
      };
    };
}
