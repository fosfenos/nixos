{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.strings) fileContents;
in
{
  flake.homeModules.desktop = config.flake.homeModules.emacs;
  flake.homeModules.emacs =
    { osConfig, pkgs, ... }:
    let
      inherit (osConfig.theme) colors font;

      packages = epkgs: [
        # THEME
        epkgs.gruvbox-theme

        # GENERAL
        epkgs.no-littering
        epkgs.meow
        epkgs.vertico
        epkgs.orderless
        epkgs.marginalia
        epkgs.consult
        epkgs.embark
        epkgs.embark-consult
        epkgs.magit
        epkgs.eglot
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
        # `rust-ts-mode` is built in; only its grammar comes from here.
        (epkgs.treesit-grammars.with-grammars (grammars: singleton grammars.tree-sitter-rust))

        # HASKELL
        epkgs.haskell-mode

        # RACKET
        epkgs.racket-mode
      ];
    in
    {
      # `init.el` is loaded as `default.el`, before `~/.config/emacs/init.el`.
      packages =
        singleton
        <| (pkgs.emacsPackagesFor pkgs.emacs-pgtk).emacsWithPackages (
          epkgs:
          packages epkgs
          ++ singleton (
            epkgs.trivialBuild {
              pname = "default";
              src = pkgs.writeText "default.el" (
                /* elisp */ ''
                  ;;; default.el --- Andi's Emacs configuration -*- lexical-binding: t; -*-

                  (defconst andi/theme-mono-font "${font.mono.name}-${toString font.mono.size}")
                  (defconst andi/theme-hl-line "#${colors.base01}")

                ''
                + fileContents ./init.el
              );
              version = "0.1.0";
              packageRequires = packages epkgs;
            }
          )
        );

      # Emacs uses `$XDG_CONFIG_HOME/emacs` once `~/.emacs.d` does not exist.
      xdg.config.files."emacs".type = "directory";
    };
}
