final: prev:
let
  inherit (prev.attrsets) attrNames attrValues mapAttrs;
  inherit (prev.lists)
    all
    concatLists
    reverseList
    singleton
    take
    ;
  inherit (prev.strings) concatStringsSep splitString;
  inherit (prev.trivial) const;
  inherit (prev.types)
    addCheck
    attrsOf
    coercedTo
    listOf
    strMatching
    ;

  octet = "(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])";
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

    # Home LAN `/24` network prefix of an IPv4 address.
    ipv4Subnet =
      address:
      (
        address
        |> splitString "."
        |> take 3
        |> concatStringsSep "."
      )
      + ".0/24";
  };

  types = prev.types // {
    dns = {
      # Uppercase is reserved for record types and derived options.
      label = strMatching "[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?";

      # Rendered like `HOSTNAME`: `sibila.home.arpa`, without the trailing dot.
      hostname = strMatching "[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)*";

      # Root first: `sibila.home.arpa` is `[ "arpa" "home" "sibila" ]`.
      # Eagerly checks elements so `coercedTo name singleton (listOf name)` does not wrap a list of names.
      name = addCheck (listOf final.types.dns.label) (all final.types.dns.label.check) // {
        render = labels: "${labels |> reverseList |> concatStringsSep "."}.";
      };

      rrset = elemType: coercedTo elemType singleton (listOf elemType);

      ipv4 = strMatching "${octet}\\.${octet}\\.${octet}\\.${octet}";
      ipv6 = strMatching "[0-9a-fA-F:]+";

      # A misspelled option (e.g. `SYSTME`) is a type error, not a new child.
      # Strict in its names, so a child defined under `mkIf false` does not exist.
      children =
        elemType: addCheck (attrsOf elemType) (attrs: all final.types.dns.label.check (attrNames attrs));
    };
  };
}
