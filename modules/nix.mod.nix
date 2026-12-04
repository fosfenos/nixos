{
  config,
  self,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.attrsets) attrNames;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.strings) toJSON;
in
{
  flake.nixosModules.base = config.flake.nixosModules.nix;
  flake.nixosModules.nix =
    { pkgs, ... }:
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

      systemd.tmpfiles.rules = singleton "d /nix/tmp 0755 root root -";

      system.disableInstallerTools = true;

      nix.channel.enable = false;

      nix.optimise.automatic = true;

      nix.package = pkgs.nixVersions.latest;
    };

  flake.nixosModules.desktop = config.flake.nixosModules.nix-shortcuts;
  flake.nixosModules.nix-shortcuts =
    { config, pkgs, ... }:
    let
      nix = getExe config.nix.package;
    in
    {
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
