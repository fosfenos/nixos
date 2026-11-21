{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.strings) fileContents;
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    let
      packages = epkgs: [
        # THEME
        epkgs.gruvbox-theme

        # GENERAL
        epkgs.meow
        epkgs.vertico
        epkgs.orderless
        epkgs.marginalia
        epkgs.consult
        epkgs.embark
        epkgs.embark-consult
        epkgs.magit
        epkgs.eglot
        epkgs.lsp-mode
        epkgs.corfu
        epkgs.yasnippet
        epkgs.projectile
        epkgs.indent-bars
        epkgs.apheleia
        epkgs.envrc

        # UTILS
        epkgs.move-text

        # NIX
        epkgs.nix-mode
        epkgs.nixfmt

        # RUST
        epkgs.rustic

        # HASKELL
        epkgs.haskell-mode

        # RACKET
        epkgs.racket-mode
      ];
    in
    {
      # `init.el` is loaded as `default.el`, before `~/.emacs.d/init.el`.
      home.packages =
        singleton
        <| (pkgs.emacsPackagesFor pkgs.emacs-pgtk).emacsWithPackages (
          epkgs:
          packages epkgs
          ++ singleton (
            epkgs.trivialBuild {
              pname = "default";
              src = pkgs.writeText "default.el" <| fileContents ./init.el;
              version = "0.1.0";
              packageRequires = packages epkgs;
            }
          )
        );
    };
}
