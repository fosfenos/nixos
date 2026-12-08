final: prev:
let
  inherit (prev) isAttrs isBool isInt;
  inherit (prev.attrsets)
    attrNames
    genAttrs
    intersectAttrs
    isDerivation
    mapAttrs
    mapAttrsToList
    removeAttrs
    ;
  inherit (prev.cli) toCommandLine;
  inherit (prev.lists)
    concatLists
    flatten
    singleton
    sortOn
    toList
    ;
  inherit (prev.strings)
    concatLines
    concatStringsSep
    replaceStrings
    stringLength
    ;
  inherit (prev.trivial) boolToString const flip;
in
{
  generators = prev.generators // {
    # OpenSSH client config.
    toSSHConfig =
      attrs:
      let
        render =
          value:
          if value == true then
            "yes"
          else if value == false then
            "no"
          else
            toString value;

        toLines =
          {
            indent ? "",
          }:
          attrs:
          attrs
          |> mapAttrsToList (name: value: toList value |> map (value: "${indent}${name} ${render value}"))
          |> flatten;
      in
      attrs
      |> attrNames
      # Plain options go first, as a section keyword claims the rest of the file.
      |> sortOn (name: if !isAttrs attrs.${name} then -1 else 0)
      |> map (
        name:
        let
          value = attrs.${name};
        in
        if !isAttrs value then
          toLines { } { ${name} = value; }
        else
          value
          |> attrNames
          # Specific first, general last: `x.foo.com` must precede `*.foo.com` and `*`.
          |> sortOn (pattern: -(stringLength <| replaceStrings [ "*" "?" ] [ "" "" ] pattern))
          |> map (pattern: singleton "${name} ${pattern}" ++ toLines { indent = "\t"; } value.${pattern})
          |> flatten
      )
      |> flatten
      |> concatLines;

    # lesskey(1) config format used by less.
    toLesskey =
      sections:
      sections
      |> mapAttrsToList (
        section: entries:
        let
          separator = if section == "env" then " = " else " ";
        in
        singleton "#${section}"
        ++ mapAttrsToList (
          name: value: name + separator + (toList value |> map (value: "${value}") |> concatStringsSep " ")
        ) entries
      )
      |> flatten
      |> concatLines;

    # Bazel rc files (.bazelrc).
    toBazelrc =
      commands:
      let
        formatArg =
          value:
          if isBool value then
            boolToString value
          else if isInt value then
            toString value
          else
            "${value}";

        flattenValue =
          value:
          if isAttrs value && !isDerivation value then
            value
            |> toCommandLine (option: {
              inherit option formatArg;
              sep = "=";
              explicitBool = false;
            })
          else
            value;

        renderCommand =
          command: flags:
          flags
          |> mapAttrs (const flattenValue)
          |> toCommandLine (name: {
            option = "${command} --${name}";
            sep = "=";
            explicitBool = true;
            inherit formatArg;
          });

        directives = [
          "import"
          "try-import"
        ];
      in
      (
        commands
        |> intersectAttrs (genAttrs directives <| const null)
        |> toCommandLine (option: {
          inherit option formatArg;
          sep = " ";
          explicitBool = false;
        })
      )
      ++ (
        commands
        |> flip removeAttrs directives
        |> mapAttrsToList renderCommand
        |> concatLists
      )
      |> concatLines;
  };
}
