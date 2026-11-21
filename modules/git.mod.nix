{ lib, ... }:
let
  inherit (lib.generators) toGitINI toYAML;
in
{
  flake.homeModules.desktop =
    { pkgs, ... }:
    {
      packages = [
        pkgs.gh
        pkgs.gitMinimal
      ];

      xdg.config.files."gh/config.yml".text = toYAML { } {
        version = 1;
      };

      # Other features (e.g. difftastic) add to `value`.
      xdg.config.files."git/config" = {
        generator = toGitINI;
        value = {
          user.name = "andi";
          user.email = "ti.chiamo.ti.chiamo.chimera@gmail.com";

          fetch.fsckObjects = true;
          receive.fsckObjects = true;
          transfer.fsckObjects = true;

          url."ssh://git@github.com/".pushInsteadOf = "https://github.com/";
        };
      };
    };
}
