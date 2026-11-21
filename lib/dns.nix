final: prev:
let
  inherit (prev.attrsets) attrNames;
  inherit (prev.lists) all singleton;
  inherit (prev.types)
    addCheck
    coercedTo
    lazyAttrsOf
    listOf
    strMatching
    ;
in
{
  types = prev.types // {
    dns = {
      # Lowercase only: uppercase names are reserved for record types and
      # derived options (`A`, `SYSTEM`, `NIXOS`, ...).
      label = strMatching "[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?";

      # Root-first list of labels: `sibila.home.arpa` is `[ "arpa" "home" "sibila" ]`.
      name = listOf final.types.dns.label;

      # A record set accepts one value or a list of values.
      rrset = elemType: coercedTo elemType singleton (listOf elemType);

      ipv4 = strMatching "([0-9]{1,3}\\.){3}[0-9]{1,3}";
      ipv6 = strMatching "[0-9a-fA-F:]+";

      # Child nodes of the tree; an undeclared name that is not a valid label
      # (e.g. a misspelled `SYSTEM`) is a type error instead of a new child.
      children =
        elemType:
        addCheck (lazyAttrsOf elemType) (attrs: all final.types.dns.label.check (attrNames attrs));
    };
  };
}
