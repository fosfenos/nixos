final: prev:
let
  inherit (prev.attrsets) unionOfDisjoint;
in
{
  options = prev.options // {
    # Options under an option of submodule type, as the submodule declares them.
    getChildOptions = { type, loc, ... }: type.getSubOptions loc;

    # Declared by several files, the submodules merge: each file adds its own fields.
    mkSubmoduleOption =
      attrs: module:
      final.options.mkOption
      <| unionOfDisjoint attrs {
        type = final.types.submodule module;
      };
  };
}
