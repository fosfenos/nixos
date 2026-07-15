{
  lib,
  inputs,
  config,
  ...
}:
let
  inherit (lib.lists) any;
  inherit (lib.modules)
    mkAliasOptionModule
    mkDefault
    mkIf
    mkMerge
    ;
  inherit (lib.strings) hasPrefix;
in
{
  imports = [
    (mkAliasOptionModule [ "secrets" ] [ "age" "secrets" ])
    inputs.agenix.nixosModules.age
  ];

  config = mkMerge [
    {
      age.identityPaths = mkDefault [ ];
    }

    (mkIf (config.age.identityPaths |> any (hasPrefix "/media/key")) {
      boot.initrd.availableKernelModules = {
        exfat = true;
        usb_storage = true;
        uas = true;
      };

      fileSystems."/media/key" = {
        device = "/dev/disk/by-label/${config.networking.hostName}.s";
        fsType = "exfat";
        options = [
          "ro"
          "umask=0077"
        ];
        neededForBoot = true;
      };
    })
  ];
}
