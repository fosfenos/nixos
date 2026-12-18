{
  description = "Andi's NixOS!";

  nixConfig = {
    experimental-features = [
      "flakes"
      "nix-command"
      "pipe-operators"
    ];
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
    inputs.crane.follows = "crane";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.pre-commit.follows = "";
    inputs.rust-overlay.follows = "rust-overlay";
  };

  inputs.crane = {
    url = "github:ipetkov/crane";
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
    inputs.defingerprinter.inputs.crane.follows = "crane";
    inputs.flake-parts.follows = "flake-parts";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # Indirection so Nix asks for `pipe-operators` before parsing files that use it.
  outputs = inputs: import ./flake.output.nix inputs;
}
