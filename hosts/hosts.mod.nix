# TRANSITIONAL: `mkHost` moved unchanged from `flake.nix`; replaced by
# aggregates in phase 3 and by the DNS tree in phase 4.
{ inputs, self, ... }:
let
  inherit (inputs) nixpkgs home-manager;

  coreModules = [
    inputs.disko.nixosModules.disko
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
  flake.nixosConfigurations = {
    sibila = mkHost ./sibila/configuration.nix null;
    antigona = mkHost ./antigona/configuration.nix ../home/hosts/antigona;

    sibila-iso = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit self inputs; };
      modules = coreModules ++ [
        ./sibila/configuration.nix
        ./system/iso.nix
        { iso.enable = true; }
      ];
    };

    antigona-iso = nixpkgs.lib.nixosSystem {
      specialArgs = { inherit self inputs; };
      modules = coreModules ++ [
        ./antigona/configuration.nix
        ./system/iso.nix
        { iso.enable = true; }
      ];
    };
  };
}
