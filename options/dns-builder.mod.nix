{ inputs, lib, ... }:
let
  inherit (lib.modules) evalModules mkDefault;
  inherit (lib.options) mkOption mkSubmoduleOption;
  inherit (lib.types) nullOr submodule;

  buildMachineOptions =
    (evalModules {
      modules = [
        "${inputs.nixpkgs}/nixos/modules/config/nix-remote-build.nix"
        { _module.check = false; }
      ];
    }).options.nix.buildMachines.type.nestedTypes.elemType.getSubModules;
in
{
  options.flake.dns = mkSubmoduleOption { } (
    { config, ... }:
    {
      options.BUILDER = mkOption {
        type =
          nullOr
          <| submodule {
            imports = buildMachineOptions;

            hostName = mkDefault config.HOSTNAME;
          };
        default = null;
        description = "Configuration for using this node as a Nix remote builder.";
      };
    }
  );
}
