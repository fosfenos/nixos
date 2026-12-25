{
  PACKAGE =
    { pkgs, ... }:
    pkgs.buildEnv {
      name = "lua-environment";
      paths = [
        pkgs.lua
        pkgs.lua-language-server
      ];
    };
}
