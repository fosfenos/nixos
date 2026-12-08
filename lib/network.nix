final: prev:
let
  inherit (prev.strings) hasInfix hasPrefix match;
in
{
  network = {
    isLoopback = address: match "127\\..*|::1|fd.*" address != null;

    isAddressV6 = address: hasInfix ":" address;
    isAddressV4 = address: !hasInfix ":" address;

    isSocketAddressV6 = address: hasPrefix "[" address;
    isSocketAddressV4 = address: !hasPrefix "[" address;

    familyOf = address: if match "\\[.*|.*:.*:.*" address != null then "v6" else "v4";
  };
}
