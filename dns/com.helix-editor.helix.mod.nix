{ lib, node, ... }:
let
  inherit (lib.lists) singleton;
in
{
  SOURCE = "github:helix-editor/helix/master";

  PACKAGE =
    { pkgs, ... }:
    pkgs.callPackage "${node.SOURCE}/default.nix" {
      gitRev = node.SOURCE.rev;

      # WORKAROUND: tree-sitter-perl's bundled `src/bsearch.c` defines `void *bsearch(...)`,
      # which collides with glibc 2.43+'s C23 `_Generic` macro for `bsearch`.
      grammarOverlays = singleton (
        _: prev: {
          perl = prev.perl.overrideAttrs (old: {
            postPatch = (old.postPatch or "") + /* bash */ ''
              substituteInPlace src/bsearch.c \
                --replace-fail 'void *bsearch(' $'#undef bsearch\nvoid *bsearch('
            '';
          });
        }
      );
    };
}
