{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  PACKAGE =
    { pkgs, ... }:
    pkgs.buildEnv {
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
        wrapProgram "$out/bin/cargo" \
          --set-default CARGO_NET_GIT_FETCH_WITH_CLI true

        wrapProgram "$out/bin/rust-analyzer" \
          --set-default RUST_SRC_PATH ${pkgs.rustPlatform.rustLibSrc}
      '';
    };
}
