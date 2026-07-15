{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.attrsets) filterAttrs mapAttrsToList;
  inherit (lib.meta) getExe;
  inherit (lib.strings) toJSON;

  bat-cache-nu = pkgs.writeText "bat-cache.nu" ''
    print "refreshing bat cache..."

    let users = r##'${
      config.users.users
      |> filterAttrs (_: user: user.isNormalUser)
      |> mapAttrsToList (name: _: name)
      |> toJSON
    }'## | from json

    for user in $users {
      ^${pkgs.util-linux}/bin/runuser --user $user -- ${getExe pkgs.bat} cache --build
    }
  '';
in
{
  system.activationScripts.bat.text = ''
    ${getExe pkgs.nushell} ${bat-cache-nu}
  '';
}
