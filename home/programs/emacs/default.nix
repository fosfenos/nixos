{ lib, pkgs, ... }:
let
  inherit (lib.strings) fileContents;
in
{
  programs.emacs = {
    enable = true;
    package = pkgs.emacs-pgtk;

    extraPackages = epkgs: [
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

    extraConfig = fileContents ./init.el;
  };
}
