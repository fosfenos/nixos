{ pkgs, ... }:
{
  programs.emacs = {
    enable = true;
    package = pkgs.emacs-pgtk;

    extraPackages = epkgs: [
      # theme
      epkgs.gruvbox-theme

      # general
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

      # utils
      epkgs.move-text

      # nix
      epkgs.nix-mode
      epkgs.nixfmt

      # rust
      epkgs.rustic

      # haskell
      epkgs.haskell-mode

      # racket
      epkgs.racket-mode
    ];

    extraConfig = builtins.readFile ./init.el;
  };
}
