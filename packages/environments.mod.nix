{ ... }:
{
  # No mkShell hooks: projects linking nixpkgs libraries also need a devShell.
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
          # Bazel's auto-configured C/C++ toolchain links through 'cc' from PATH.
          pkgs.stdenv.cc

          # rustc, cargo and clippy are fetched by rules_rust (MODULE.bazel)
          pkgs.bazel_7
          pkgs.rustfmt
          pkgs.rust-analyzer
          pkgs.lldb
        ];
      };
    };
}
