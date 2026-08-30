{
  description = "Racket devshell";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    {
      self,
      nixpkgs,
    }:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;

      inherit (nixpkgs) lib;
      inherit (lib.lists) singleton;
    in
    {
      templates.default.path = ./.;

      devShells.x86_64-linux.default = pkgs.mkShell {
        packages = singleton pkgs.racket;
      };
    };
}
