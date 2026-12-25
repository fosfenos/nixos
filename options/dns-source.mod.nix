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
    boolToString
    importJSON
    mapNullable
    throwIfNot
    ;
  inherit (lib.types) nullOr str;

  lock = importJSON ../sources.lock.json;

  mkUpgrade =
    {
      hostname,
      isRoot,
      pkgs,
      targets,
    }:
    let
      nix = getExe pkgs.nixVersions.latest;
    in
    pkgs.writers.writeNuBin ("upgrade" + optionalString (hostname != "") ".${hostname}") /* nu */ ''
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
        $entry | get --optional rev | default $entry.narHash
      }

      # Updates sources under this DNS node (and flake.lock at the root).
      def main [] {
        let root = find-root
        let lock_file = $root | path join "sources.lock.json"
        let targets = ${toJSON <| toJSON targets} | from json

        ${optionalString isRoot /* nu */ ''
          cd $root
          ^${nix} flake update
        ''}

        let existing = if ($lock_file | path exists) {
          open $lock_file
        } else {
          {}
        }

        mut updated = if ${boolToString isRoot} {
          {}
        } else {
          $existing
        }

        for target in $targets {
          let result = ^${nix} flake prefetch --json --refresh $target.ref | from json
          let locked = $result.locked | upsert narHash $result.hash | sort-record
          let old = $existing | get --optional $target.hostname

          if $old == null {
            print $"Added ($target.hostname) from ($target.ref): (revision-of $locked)"
          } else if $old == $locked {
            print $"Unchanged ($target.hostname): (revision-of $locked)"
          } else {
            print $"Upgraded ($target.hostname) from ($target.ref): (revision-of $old) -> (revision-of $locked)"
          }

          $updated = ($updated | upsert $target.hostname $locked)
        }

        let sorted = $updated | sort-record
        $"($sorted | to json --indent 2)\n" | save --force $lock_file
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
            locked =
              throwIfNot (hasAttr config.HOSTNAME lock)
                "Source '${config.HOSTNAME}' is not in `sources.lock.json`; run `nix run .#dns.${concatStringsSep "." config.FQDN}.upgrade` to lock it."
                lock.${config.HOSTNAME};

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
