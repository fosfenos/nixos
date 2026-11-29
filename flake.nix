{
  description = "Andi's NixOS!";

  nixConfig = {
    experimental-features = [
      "cgroups"
      "flakes"
      "nix-command"
      "pipe-operators"
    ];

    # Here rather than in a module, so the build that adds autolith can already substitute
    # it once the flake configuration is accepted (prompted, or `--accept-flake-config`).
    extra-substituters = [
      "https://symbolics.cachix.org"
    ];
    extra-trusted-public-keys = [
      "symbolics.cachix.org-1:Wdgpxequ4fzP4FAckIf4MqMG9OpNxWz6CttNwiGf4AI="
    ];

    builders-use-substitutes = true;
    flake-registry = "";
    http-connections = 50;
    show-trace = true;
    trusted-users = [
      "@build"
      "@wheel"
      "@admin"
    ];
    use-cgroups = true;
    use-xdg-base-directories = true;
    warn-dirty = false;
  };

  inputs.nixpkgs = {
    url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  inputs.flake-parts = {
    url = "github:hercules-ci/flake-parts";
    inputs.nixpkgs-lib.follows = "nixpkgs";
  };

  inputs.nixos-facter = {
    url = "github:nix-community/nixos-facter-modules";
  };
  inputs.disko = {
    url = "github:nix-community/disko";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  inputs.hjem = {
    url = "github:feel-co/hjem";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  inputs.agenix = {
    url = "github:ryantm/agenix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  inputs.niri = {
    # url = "github:sodiboo/niri-flake";
    url = "github:epireyn/niri-flake";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.nixpkgs-stable.follows = "nixpkgs";
  };
  inputs.helium = {
    url = "github:amaanq/helium-flake";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.ublock = {
    url = "github:imputnet/uBlock";
    flake = false;
  };

  inputs.lanzaboote = {
    url = "github:nix-community/lanzaboote/v1.1.0";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.pre-commit.follows = "";
    inputs.rust-overlay.follows = "rust-overlay";
  };

  inputs.rust-overlay = {
    url = "github:oxalica/rust-overlay";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  inputs.vpn-confinement = {
    url = "github:Maroka-chan/VPN-Confinement";
  };

  inputs.autolith = {
    url = "github:lambda-symbolics/autolith";
    # Keeps its own pinned nixpkgs: that is what symbolics.cachix.org has built.
    inputs.flake-parts.follows = "flake-parts";
  };

  # Indirection so Nix asks for `pipe-operators` before parsing files that use it.
  outputs = inputs: import ./flake.output.nix inputs;
}
