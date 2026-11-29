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
      children =
        elemType:
        addCheck (lazyAttrsOf elemType) (attrs: all final.types.dns.label.check (attrNames attrs));
    };
  };
}
