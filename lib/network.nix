final: prev:
let
  inherit (prev.strings) hasInfix hasPrefix match;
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
  };
}
