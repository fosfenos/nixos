final: prev:
let
  inherit (prev) hashString;
  inherit (prev.strings)
    hasInfix
    hasPrefix
    match
    substring
    ;
in
{
  network = {
    isLoopback = address: match "127\\..*|::1" address != null;
    isPrivate =
      address:
      match "10\\..*|172\\.(1[6-9]|2[0-9]|3[01])\\..*|192\\.168\\..*|f[cd][0-9a-fA-F]{2}:.*" address
      != null;

    isAddressV6 = address: hasInfix ":" address;
    isAddressV4 = address: !hasInfix ":" address;

    isSocketAddressV6 = address: hasPrefix "[" address;
    isSocketAddressV4 = address: !hasPrefix "[" address;

    familyOf = address: if match "\\[.*|.*:.*:.*" address != null then "v6" else "v4";

    # Deterministic IPv6 Unique Local Address `/48` prefix derived from a name.
    ula =
      string:
      let
        hash = hashString "sha256" string;
      in
      "fd${substring 0 2 hash}:${substring 2 4 hash}:${substring 6 4 hash}";
  };
}
