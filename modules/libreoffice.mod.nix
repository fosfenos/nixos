{ config, lib, ... }:
let
  inherit (lib.attrsets) genAttrs;
  inherit (lib.trivial) const flip;
in
{
  flake.homeModules.desktop = config.flake.homeModules.libreoffice;
  flake.homeModules.libreoffice =
    { pkgs, ... }:
    {
      packages = [
        pkgs.libreoffice-qt
        pkgs.hunspellDicts.en_US
        pkgs.hunspellDicts.en_GB-ize
        pkgs.hunspellDicts.pt_BR
      ];

      xdg.mime-apps.default-applications =
        flip genAttrs (const "libreoffice-writer.desktop") [
          "application/msword"
          "application/rtf"
          "application/vnd.oasis.opendocument.text"
          "application/vnd.oasis.opendocument.text-template"
          "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
          "application/vnd.openxmlformats-officedocument.wordprocessingml.template"
          "text/rtf"
        ]
        // flip genAttrs (const "libreoffice-calc.desktop") [
          "application/csv"
          "application/vnd.ms-excel"
          "application/vnd.oasis.opendocument.spreadsheet"
          "application/vnd.oasis.opendocument.spreadsheet-template"
          "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
          "application/vnd.openxmlformats-officedocument.spreadsheetml.template"
          "text/csv"
          "text/tab-separated-values"
        ]
        // flip genAttrs (const "libreoffice-impress.desktop") [
          "application/vnd.ms-powerpoint"
          "application/vnd.oasis.opendocument.presentation"
          "application/vnd.oasis.opendocument.presentation-template"
          "application/vnd.openxmlformats-officedocument.presentationml.presentation"
          "application/vnd.openxmlformats-officedocument.presentationml.template"
        ]
        // flip genAttrs (const "libreoffice-draw.desktop") [
          "application/vnd.oasis.opendocument.graphics"
          "application/vnd.oasis.opendocument.graphics-template"
        ];
    };
}
