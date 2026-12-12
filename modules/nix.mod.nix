top@{
  inputs,
  lib,
  self,
  ...
}:
let
  inherit (lib.attrsets)
    attrNames
    filterAttrs
    mapAttrs
    mapAttrsToList
    ;
  inherit (lib.dns) concatMapTree;
  inherit (lib.lists) optional singleton;
  inherit (lib.meta) getExe;
  inherit (lib.modules) evalModules mkDefault;
  inherit (lib.options) mkOption mkSubmoduleOption;
  inherit (lib.strings) toJSON;
  inherit (lib.trivial) const;
  inherit (lib.types) isType nullOr submodule;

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

  config.flake.nixosModules.base = top.config.flake.nixosModules.nix;
  config.flake.nixosModules.nix =
    {
      config,
      node,
      pkgs,
      ...
    }:
    {
      programs.nh = {
        enable = true;

        clean.enable = true;
        clean.extraArgs = "--keep 5 --keep-since 14d --no-gcroots";
      };

      nix.settings = (import ../flake.nix).nixConfig // {
        build-dir = "/nix/tmp";

        connect-timeout = 5;
        download-attempts = 3;

        cores = 0;
        max-jobs = "auto";
      };

      nix.distributedBuilds = config.nix.buildMachines != [ ];
      nix.buildMachines =
        self.dns
        |> concatMapTree ({ BUILDER, FQDN, ... }: optional (BUILDER != null && FQDN != node.FQDN) BUILDER);

      nix.registry =
        filterAttrs (const <| isType "flake") inputs // { default = inputs.nixpkgs; }
        |> mapAttrs (_: flake: { inherit flake; });

      nix.nixPath = config.nix.registry |> mapAttrsToList (name: const "${name}=flake:${name}");

      systemd.tmpfiles.rules = singleton "D /nix/tmp 0755 root root -";

      system.disableInstallerTools = true;

      nix.channel.enable = false;

      nix.optimise.automatic = true;

      nix.package = pkgs.nixVersions.latest;
    };

  config.flake.nixosModules.desktop = top.config.flake.nixosModules.nix-shortcuts;
  config.flake.nixosModules.nix-shortcuts =
    { config, pkgs, ... }:
    let
      nix = getExe config.nix.package;
    in
    {
      nix.settings.trusted-users = singleton "@wheel";

      environment.systemPackages = [
        pkgs.nix-index
        pkgs.nix-output-monitor
      ];

      # `> rust python` is `nix shell` of those packages, `* cowsay hi` is `nix run`:
      # a name of this flake (the configuration of the running system) or of nixpkgs.
      programs.nushell.interactiveShellInit = /* nu */ ''
        def >? []: string -> string {
          if ($in | str contains "#") or ($in | str contains ":") {
            $in
          } else if $in in ${toJSON <| attrNames self.packages.${pkgs.stdenv.hostPlatform.system}} {
            "path:${self}#" + $in
          } else {
            "path:${inputs.nixpkgs}#" + $in
          }
        }

        def --wrapped * [program: string = "", ...arguments] {
          ^${nix} run ($program | >?) -- ...$arguments
        }

        def --wrapped > [...arguments: string] {
          ^${nix} shell ...($arguments | each { >? })
        }
      '';
    };
}
