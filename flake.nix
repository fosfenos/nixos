{
  description = "Andi's NixOS!";

  nixConfig = {
    extra-substituters = [
      "https://cache.garnix.io/"
      "https://nix-community.cachix.org/"
      "https://niri.cachix.org/"
    ];

    extra-trusted-public-keys = [
      "cache.garnix.io:CTFPyKSLcx5RMJKfLo5EEPUObbA78b0YQ2DTCJXqr9g="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "niri.cachix.org-1:Wv00m07PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964="
    ];

    experimental-features = [
      "cgroups"
      "flakes"
      "nix-command"
      "pipe-operators"
    ];

    builders-use-substitutes = true;
    flake-registry = "";
    http-connections = 50;
    show-trace = true;
    trusted-users = [
      "root"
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

  inputs.nixos-facter = {
    url = "github:nix-community/nixos-facter-modules";
  };
  inputs.disko = {
    url = "github:nix-community/disko";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  inputs.home-manager = {
    url = "github:nix-community/home-manager";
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
    inputs.xwayland-satellite-stable.url = "github:Supreeeme/xwayland-satellite/v0.8.3";
  };
  inputs.helium = {
    url = "github:amaanq/helium-flake";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.ublock = {
    url = "github:imputnet/uBlock";
    flake = false;
  };

  inputs.run0-sudo-shim = {
    url = "github:LordGrimmauld/run0-sudo-shim";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  inputs.lanzaboote = {
    url = "github:nix-community/lanzaboote/v1.1.0";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  inputs.vpn-confinement = {
    url = "github:Maroka-chan/VPN-Confinement";
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      coreModules = [
        inputs.disko.nixosModules.disko
        inputs.run0-sudo-shim.nixosModules.default
      ];

      mkHost =
        hostConfig: homeConfig:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit self inputs; };
          modules =
            coreModules
            ++ [
              hostConfig
            ]
            ++ nixpkgs.lib.lists.optionals (homeConfig != null) [
              home-manager.nixosModules.home-manager
              {
                home-manager.useGlobalPkgs = true;
                home-manager.useUserPackages = true;

                home-manager.extraSpecialArgs = {
                  inherit self inputs;
                };

                home-manager.users.andi = import homeConfig;
              }
            ];
        };
    in
    {
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;

      nixosConfigurations = {
        sibila = mkHost ./hosts/sibila/configuration.nix null;
        antigona = mkHost ./hosts/antigona/configuration.nix ./home/hosts/antigona;

        sibila-iso = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit self inputs; };
          modules = coreModules ++ [
            ./hosts/sibila/configuration.nix
            ./hosts/system/iso.nix
            { iso.enable = true; }
          ];
        };

        antigona-iso = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit self inputs; };
          modules = coreModules ++ [
            ./hosts/antigona/configuration.nix
            ./hosts/system/iso.nix
            { iso.enable = true; }
          ];
        };
      };
    };
}
