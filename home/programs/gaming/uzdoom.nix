{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.generators) toINI;
  inherit (lib.hm.dag) entryAfter;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;

  uzdoomData = path: "${config.xdg.dataHome}/games/uzdoom/${path}";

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
        dir="${config.xdg.configHome}/uzdoom"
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

  home.activation.uzdoomIni = entryAfter (singleton "writeBoundary") "run ${getExe mergeIni}";
}
