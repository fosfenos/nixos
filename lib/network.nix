final: prev:
let
  inherit (prev) hashString;
  inherit (prev.lists) elemAt range singleton;
  inherit (prev.strings)
    concatStringsSep
    hasInfix
    hasPrefix
    match
    stringLength
    substring
    ;
  inherit (prev.trivial) fromHexString mod;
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

    # Deterministic locally-administered unicast MAC address derived from a name.
    mac =
      string:
      let
        # Per-flake salt isolating derived MAC addresses from other configurations
        # using this function. Regenerate randomly (e.g. from `/dev/urandom`) if copied.
        namespaceSalt = "TUjbOjLKlwykqrStrkvOZCnckD1gTYz37cqxx2cy8ipfbZwGPkPXc99HqpuiTGp";

        hash =
          assert stringLength namespaceSalt == 63;
          hashString "sha256" (namespaceSalt + string);

        head =
          substring 0 1 hash
          + (
            substring 1 1 hash
            |> fromHexString
            |> (n: mod n 4)
            |> elemAt [
              # Locally-administered (bit 1 = 1) and unicast (bit 0 = 0).
              "2"
              "6"
              "a"
              "e"
            ]
          );

        tail = range 1 5 |> map (i: substring (i * 2) 2 hash);
      in
      singleton head ++ tail |> concatStringsSep ":";

    # Deterministic IPv6 Unique Local Address `/48` prefix derived from a name.
    ula =
      string:
      let
        hash = hashString "sha256" string;
      in
      "fd${substring 0 2 hash}:${substring 2 4 hash}:${substring 6 4 hash}";
  };
}
