_final: _prev:
let
  inherit (builtins) fetchTree;
in
{
  sources = {
    inherit fetchTree;
  };
}
