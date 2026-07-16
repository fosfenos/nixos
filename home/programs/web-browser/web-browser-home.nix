{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.strings) toJSON;
  inherit (lib.trivial) flip const;
  inherit (lib.attrsets) genAttrs;
  inherit (lib.lists) singleton;

  common = import ./web-browser-common.nix { inherit inputs lib; };
in
{
  xdg.configFile."net.imput.helium/Default/Preferences".text = toJSON common.preferences;

  xdg.mimeApps.defaultApplications = flip genAttrs (const "helium.desktop") [
    "application/rdf+xml"
    "application/rss+xml"
    "application/xhtml+xml"
    "application/xhtml_xml"
    "application/xml"
    "text/html"
    "text/xml"
    "x-scheme-handler/http"
    "x-scheme-handler/https"
  ];

  home.packages = singleton inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.default;
}
