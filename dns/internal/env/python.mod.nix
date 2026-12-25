{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  PACKAGE =
    { pkgs, ... }:
    pkgs.buildEnv {
      name = "python-environment";
      paths = [
        pkgs.python3
        pkgs.uv
        pkgs.ty
        pkgs.ruff
      ];

      # uv's own Pythons are prebuilt binaries that do not run on NixOS.
      nativeBuildInputs = singleton pkgs.makeWrapper;
      postBuild = /* bash */ ''
        for binary in uv uvx; do
          wrapProgram "$out/bin/$binary" \
            --set-default UV_PYTHON_PREFERENCE only-system \
            --set-default UV_PYTHON ${getExe pkgs.python3}
        done
      '';
    };
}
