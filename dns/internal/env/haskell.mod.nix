{
  PACKAGE =
    { pkgs, ... }:
    pkgs.buildEnv {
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
}
