{
  description = "Rust devshell";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in
    {
      templates.default.path = ./.;

      devShells.x86_64-linux.default = pkgs.mkShell {
        packages = [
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

        env.RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
      };
    };
}
