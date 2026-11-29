{ inputs, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.strings) makeBinPath;
in
{
  # The binary cache is in `nixConfig` of flake.nix.
  flake.homeModules.desktop =
    { pkgs, ... }:
    {
      # The agent's shell commands find these tools even where the user's PATH lacks them.
      packages =
        singleton
        <| pkgs.callPackage (
          {
            autolith,
            bfs,
            diffutils,
            file,
            findutils,
            gawk,
            gnused,
            gnutar,
            gzip,
            jq,
            makeWrapper,
            ripgrep,
            symlinkJoin,
            ugrep,
            unzip,
            which,
          }:
          symlinkJoin {
            inherit (autolith) name meta;

            paths = singleton autolith;
            nativeBuildInputs = singleton makeWrapper;

            # No compilers: projects bring their own toolchains through their environments.
            postBuild = /* bash */ ''
              for binary in $out/bin/*; do
                wrapProgram "$binary" --suffix PATH : ${
                  makeBinPath [
                    bfs
                    diffutils
                    file
                    findutils
                    gawk
                    gnused
                    gnutar
                    gzip
                    jq
                    ripgrep
                    ugrep
                    unzip
                    which
                  ]
                }
              done
            '';
          }
        ) { autolith = inputs.autolith.packages.${pkgs.stdenv.hostPlatform.system}.default; };
    };
}
