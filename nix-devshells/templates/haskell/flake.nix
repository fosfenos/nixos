{
  description = "Haskell devshell";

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
          pkgs.ghc
          pkgs.cabal-install
          pkgs.hlint
          pkgs.ghcid
          pkgs.haskell-language-server
          pkgs.fourmolu
        ];
      };
    };
}
