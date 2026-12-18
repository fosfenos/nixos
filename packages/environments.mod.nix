{ lib, ... }:
let
  inherit (lib.attrsets) recursiveUpdate;
  inherit (lib.generators) toBazelrc;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.trivial) flip;

  # Curated Bazel 9 defaults based on bazel-contrib/bazelrc-preset.bzl.
  defaultBazelRc =
    {
      common.build_runfile_links = false;
      common.enable_platform_specific_config = true;
      common.experimental_check_external_repository_files = false;
      common.experimental_fetch_all_coverage_outputs = true;
      common.heap_dump_on_oom = true;
      common.incompatible_default_to_explicit_init_py = true;
      common.incompatible_enforce_starlark_utf8 = "error";
      common.incompatible_modify_execution_info_additive = true;
      common.module_mirrors = "https://bcr.cloudflaremirrors.com";
      common.remote_upload_local_results = false;
      common.reuse_sandbox_directories = true;
      common.sandbox_default_allow_network = false;
      common.show_result = 20;
      common.test_output = "errors";

      common.repo_env.DO_NOT_TRACK = 1;
      common.repo_env.JAVA_HOME = "../bazel_tools/jdk";

      "common:ci".announce_rc = true;
      "common:ci".color = "yes";
      "common:ci".curses = "yes";
      "common:ci".grpc_keepalive_time = "30s";
      "common:ci".lockfile_mode = "error";
      "common:ci".remote_download_outputs = "minimal";
      "common:ci".remote_local_fallback = true;
      "common:ci".remote_timeout = 3600;
      "common:ci".remote_upload_local_results = true;
      "common:ci".show_progress_rate_limit = 60;
      "common:ci".show_timestamps = true;
      "common:ci".terminal_columns = 143;

      "test:ci".flaky_test_attempts = 2;
      "test:ci".test_summary = "terse";

      "common:debug".cache_test_results = false;
      "common:debug".test_output = "streamed";
      "common:debug".test_strategy = "exclusive";
      "common:debug".test_timeout = 9999;

      "common:ruleset".check_direct_dependencies = "off";

      # Opt-in for projects registering a hermetic C++ toolchain (e.g. `@llvm//toolchain:all`).
      "common:hermetic-cc".repo_env.BAZEL_DO_NOT_DETECT_CPP_TOOLCHAIN = 1;
    }
    |> flip recursiveUpdate {
      common.per_file_copt = "external/.*@-w";
      common.host_per_file_copt = "external/.*@-w";

      common.repository_cache = "~/.cache/bazel/repo";
      common.repo_contents_cache = "~/.cache/bazel/contents";

      build.disk_cache = "~/.cache/bazel/disk";
      build.experimental_disk_cache_gc_max_size = "20G";
      build.experimental_disk_cache_gc_max_age = "30d";
    };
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
      bazelRc = defaultBazelRc |> toBazelrc |> pkgs.writeText "bazelrc";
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
          for binary in uv uvx; do
            wrapProgram "$out/bin/$binary" \
              --set-default UV_PYTHON_PREFERENCE only-system \
              --set-default UV_PYTHON ${getExe pkgs.python3}
          done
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
            --set-default CARGO_NET_GIT_FETCH_WITH_CLI true

          wrapProgram $out/bin/rust-analyzer \
            --set-default RUST_SRC_PATH ${pkgs.rustPlatform.rustLibSrc}
        '';
      };
    };
}
