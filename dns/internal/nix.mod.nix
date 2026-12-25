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
    removeAttrs
    ;
  inherit (lib.dns) concatMapTree;
  inherit (lib.lists) optional singleton;
  inherit (lib.meta) getExe;
  inherit (lib.strings) toJSON;
  inherit (lib.trivial) const;
  inherit (lib.types) isType;
in
{
  PARENT.base.NIXOS = top.node.NIXOS;
  NIXOS =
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

      nix.settings = {
        experimental-features = [
          "cgroups"
          "flakes"
          "nix-command"
          "pipe-operators"
        ];

        build-dir = "/nix/tmp";
        builders-use-substitutes = true;
        connect-timeout = 5;
        cores = 0;
        download-attempts = 3;
        download-buffer-size = 67108864;
        flake-registry = "";
        http-connections = 50;
        http3 = true;
        keep-going = true;
        max-jobs = "auto";
        max-substitution-jobs = 32;
        sandbox = true;
        show-trace = true;
        use-cgroups = true;
        use-xdg-base-directories = true;
        warn-dirty = false;
      };

      nix.distributedBuilds = config.nix.buildMachines != [ ];
      nix.buildMachines =
        self.dns
        |> concatMapTree ({ BUILDER, FQDN, ... }: optional (BUILDER != null && FQDN != node.FQDN) BUILDER);

      nix.registry = {
        default.flake = inputs.nixpkgs;
        nixpkgs.flake = inputs.nixpkgs;
      };

      nix.nixPath = config.nix.registry |> mapAttrsToList (name: const "${name}=flake:${name}");

      systemd.tmpfiles.rules = singleton "D /nix/tmp 0755 root root -";

      system.disableInstallerTools = true;

      nix.channel.enable = false;

      nix.optimise.automatic = true;

      nix.package = pkgs.nixVersions.latest;
    };

  PARENT.desktop.NIXOS = top.node.shortcuts.NIXOS;
  shortcuts.NIXOS =
    { config, pkgs, ... }:
    let
      nix = getExe config.nix.package;
    in
    {
      nix.registry =
        removeAttrs inputs [
          "self"
          "nixpkgs"
        ]
        |> filterAttrs (const <| isType "flake")
        |> mapAttrs (_: flake: { inherit flake; });

      environment.systemPackages = [
        pkgs.nix-index
        pkgs.nix-output-monitor
      ];

      # `> rust python` is `nix shell` of those packages, `* cowsay hi` is `nix run`:
      # an environment of this flake (`dns.internal.env.*`), a `dns.*` path of this flake,
      # or a package of nixpkgs.
      programs.nushell.interactiveShellInit = /* nu */ ''
        def >? []: string -> string {
          if ($in | str contains "#") or ($in | str contains ":") {
            $in
          } else if $in in ${toJSON <| attrNames self.dns.internal.env._CHILDREN} {
            "path:${self}#dns.internal.env." + $in
          } else if $in == "dns" or ($in | str starts-with "dns.") {
            "path:${self}#" + $in
          } else {
            "path:${inputs.nixpkgs}#" + $in
          }
        }

        def --wrapped * [program: string, ...arguments] {
          ^${nix} run ($program | >?) -- ...$arguments
        }

        def --wrapped > [...arguments: string] {
          ^${nix} shell ...($arguments | each { >? })
        }
      '';
    };
}
