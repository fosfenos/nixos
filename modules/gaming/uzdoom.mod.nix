{ lib, ... }:
let
  inherit (lib.generators) toINI;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    let
      uzdoomData = path: "${config.home.xdg.data.directory}/games/uzdoom/${path}";

      # Sections owned by Nix; every other section of uzdoom.ini stays
      # owned by UZDOOM
      nixIni =
        pkgs.writeText "uzdoom-nix.ini"
        <| toINI { listsAsDuplicateKeys = true; } {
          "IWADSearch.Directories".Path = uzdoomData "iwads";

          "FileSearch.Directories" = {
            Path = [
              (uzdoomData "official")
              (uzdoomData "resources")
              (uzdoomData "mods/maps")
            ];
          };

          "Global.Autoload" = { };
          "doom.Autoload" = { };
          "doom.id.doom2.Autoload" = { };
          "doom.id.doom2.kex.Autoload" = { };
        };

      mergeIni = pkgs.callPackage (
        {
          gawk,
          uutils-coreutils-noprefix,
          writeShellApplication,
        }:
        writeShellApplication {
          name = "uzdoom-merge-ini";

          runtimeInputs = [
            gawk
            uutils-coreutils-noprefix
          ];

          text = /* bash */ ''
            dir="${config.home.xdg.config.directory}/uzdoom"
            ini="$dir/uzdoom.ini"

            mkdir --parents "$dir"
            touch "$ini"

            tmp="$(mktemp --tmpdir="$dir" uzdoom.ini.XXXXXX)"
            trap 'rm --force "$tmp"' EXIT

            # Drop every managed section (UZDoom compares section names
            # case-insensitively) and keep everything else verbatim
            awk '
              FNR == NR { if ($0 ~ /^\[.*\]$/) managed[tolower($0)] = 1; next }
              /^\[.*\]$/ { skip = (tolower($0) in managed) }
              !skip
            ' "${nixIni}" "$ini" > "$tmp"

            cat "${nixIni}" >> "$tmp"
            mv "$tmp" "$ini"
          '';
        }
      ) { };
    in
    {
      home.packages = singleton pkgs.uzdoom;

      # Rewrites the Nix-owned sections of the mutable uzdoom.ini after hjem
      # links $HOME; reruns on switch whenever those sections change.
      systemd.services.uzdoom-ini = {
        description = "Merge the Nix-owned sections into uzdoom.ini";

        after = singleton "hjem-activate@${config.home.user}.service";
        wantedBy = singleton "multi-user.target";

        unitConfig.RequiresMountsFor = config.home.directory;

        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          User = config.home.user;
          ExecStart = getExe mergeIni;
        };
      };
    };
}
