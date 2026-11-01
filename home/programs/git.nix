{ lib, pkgs, ... }:
let
  inherit (lib.generators) toYAML toGitINI;
in
{
  home.packages = [
    pkgs.gh
    pkgs.gitMinimal
  ];

  xdg.configFile."gh/config.yml".text = toYAML { } {
    version = 1;
  };

  xdg.configFile."git/config".text = (
    toGitINI {
      user.name = "andi";
      user.email = "ti.chiamo.ti.chiamo.chimera@gmail.com";

      fetch.fsckObjects = true;
      receive.fsckObjects = true;
      transfer.fsckObjects = true;

      url."ssh://git@github.com/".pushInsteadOf = "https://github.com/";
    }
  );
}
