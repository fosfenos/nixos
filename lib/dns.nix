final: prev:
let
  inherit (prev.attrsets) attrNames attrValues mapAttrs;
  inherit (prev.lists) all concatLists singleton;
  inherit (prev.trivial) const;
  inherit (prev.types)
    addCheck
    attrsOf
    coercedTo
    listOf
    strMatching
    ;
in
{
  dns = {
    # Bottom-up over `_CHILDREN`: `function` gets a node and its children, already folded.
    foldTree =
      function:
      let
        walk = node: function node (node._CHILDREN |> mapAttrs (const walk));
      in
      walk;

    concatMapTree =
      function: final.dns.foldTree (node: children: function node ++ concatLists (attrValues children));
  };

  types = prev.types // {
    dns = {
      # Uppercase is reserved for record types and derived options.
      label = strMatching "[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?";

      # Rendered like `HOSTNAME`: `sibila.home.arpa`, without the trailing dot.
      hostname = strMatching "[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)*";

      # Root first: `sibila.home.arpa` is `[ "arpa" "home" "sibila" ]`.
      name = listOf final.types.dns.label;

      rrset = elemType: coercedTo elemType singleton (listOf elemType);

      ipv4 = strMatching "([0-9]{1,3}\\.){3}[0-9]{1,3}";
      ipv6 = strMatching "[0-9a-fA-F:]+";

      # A misspelled option (e.g. `SYSTME`) is a type error, not a new child.
      # Strict in its names, so a child defined under `mkIf false` does not exist.
      children =
        elemType: addCheck (attrsOf elemType) (attrs: all final.types.dns.label.check (attrNames attrs));
    };
  };
}
