{
  PACKAGE =
    { pkgs, ... }:
    pkgs.buildEnv {
      name = "clang-environment";
      paths = [
        pkgs.clang
        pkgs.clang-tools
        pkgs.lld
        pkgs.cmake-language-server
      ];
    };
}
