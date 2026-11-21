{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.base =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        pkgs.nix-index
        pkgs.nix-output-monitor
      ];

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
}
