{ lib, ... }:
let
  inherit (lib.attrsets) hasAttr optionalAttrs;
  inherit (lib.dns) concatMapTree;
  inherit (lib.lists) optional;
  inherit (lib.meta) getExe;
  inherit (lib.options) mkOption mkSubmoduleOption;
  inherit (lib.sources) fetchTree;
  inherit (lib.strings)
    concatStringsSep
    optionalString
    toJSON
    ;
  inherit (lib.trivial)
    importJSON
    mapNullable
    throwIfNot
    ;
  inherit (lib.types) nullOr str;

  lock = importJSON ../sources.lock.json;

  mkUpgradeRunner =
    pkgs:
    let
      nix = getExe pkgs.nixVersions.latest;
    in
    pkgs.writers.writeNuBin "dns-upgrade" /* nu */ ''
      def find-root []: nothing -> path {
        mut dir = $env.PWD
        while not ($dir | path join "flake.nix" | path exists) {
          let parent = $dir | path dirname
          if $parent == $dir {
            error make { msg: "not inside the flake repository (no flake.nix found)" }
          }
          $dir = $parent
        }
        $dir
      }

      def sort-record []: record -> record {
        let input = $in
        if ($input | is-empty) {
          return {}
        }
        $input
        | transpose key value
        | sort-by key
        | reduce --fold {} {|row, acc| $acc | insert $row.key $row.value }
      }

      def revision-of [entry: record]: nothing -> string {
        $entry.locked | get --optional rev | default $entry.locked.narHash
      }

      # Updates sources listed in `targets_file` (and flake.lock when `--root` is passed).
      def main [targets_file: path, --root] {
        let repo_root = find-root
        let lock_file = $repo_root | path join "sources.lock.json"
        let targets = open $targets_file

        if $root {
          cd $repo_root
          ^${nix} flake update
        }

        let existing = if ($lock_file | path exists) {
          open $lock_file
        } else {
          {}
        }

        let fetched = $targets | par-each --keep-order {|target|
          let result = ^${nix} flake prefetch --json --refresh $target.ref | from json
          let locked = $result.locked | upsert narHash $result.hash | sort-record
          let entry = { locked: $locked, ref: $target.ref } | sort-record
          { hostname: $target.hostname, entry: $entry }
        }

        mut updated = if $root {
          {}
        } else {
          $existing
        }

        for item in $fetched {
          let old = $existing | get --optional $item.hostname
          let new = $item.entry

          if $old == null {
            print $"Added ($item.hostname) from ($new.ref): (revision-of $new)"
          } else if $old == $new {
            print $"Unchanged ($item.hostname): (revision-of $new)"
          } else if ($old | get --optional ref) != $new.ref {
            let old_ref = $old | get --optional ref | default "<unknown>"
            print $"Re-locked ($item.hostname) from ($old_ref) to ($new.ref): (revision-of $new)"
          } else {
            print $"Upgraded ($item.hostname) from ($new.ref): (revision-of $old) -> (revision-of $new)"
          }

          $updated = ($updated | upsert $item.hostname $new)
        }

        let sorted = $updated | sort-record
        $"($sorted | to json --indent 2)\n" | save --force $lock_file
      }
    '';

  mkUpgrade =
    {
      hostname,
      isRoot,
      pkgs,
      targets,
    }:
    let
      suffix = optionalString (hostname != "") ".${hostname}";
      targetsFile = pkgs.writeText "targets${suffix}.json" <| toJSON targets;
    in
    pkgs.writers.writeNuBin "upgrade${suffix}" /* nu */ ''
      # Updates sources under this DNS node (and flake.lock at the root).
      def main [] {
        ^${getExe <| mkUpgradeRunner pkgs} ${targetsFile}${optionalString isRoot " --root"}
      }
    '';
in
{
  options.flake.dns = mkSubmoduleOption { } (
    { config, ... }:
    let
      isRoot = config.FQDN == [ ];

      targets =
        config
        |> concatMapTree (
          { HOSTNAME, SOURCE, ... }:
          optional (SOURCE != null) {
            hostname = HOSTNAME;
            inherit (SOURCE) ref;
          }
        );
    in
    {
      options.SOURCE = mkOption {
        type = nullOr str;
        default = null;
        apply = mapNullable (
          ref:
          let
            upgradeCommand = "nix run .#dns.${concatStringsSep "." config.FQDN}.upgrade";

            entry =
              throwIfNot (hasAttr config.HOSTNAME lock)
                "Source '${config.HOSTNAME}' is not in `sources.lock.json`; run `${upgradeCommand}` to lock it."
                lock.${config.HOSTNAME};

            locked =
              throwIfNot (entry.ref or null == ref)
                "Source '${config.HOSTNAME}' changed ref ('${entry.ref or "<missing>"}' -> '${ref}'); run `${upgradeCommand}` to re-lock it."
                entry.locked;

            tree = fetchTree locked;
          in
          {
            inherit locked ref;
            inherit (tree)
              lastModified
              lastModifiedDate
              narHash
              outPath
              ;
            rev = tree.rev or null;
            shortRev = tree.shortRev or null;
          }
        );
        description = "Unlocked flake reference for this node's source tree; read back, it is the locked source fetched via `sources.lock.json`.";
      };

      config.ACTIONS =
        { pkgs, ... }:
        optionalAttrs (isRoot || targets != [ ]) {
          upgrade = mkUpgrade {
            hostname = config.HOSTNAME;
            inherit isRoot pkgs targets;
          };
        };
    }
  );
}
