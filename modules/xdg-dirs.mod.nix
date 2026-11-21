{ lib, ... }:
let
  inherit (lib.attrsets) mapAttrs mapAttrs' nameValuePair;

  # History files that tools would otherwise write straight into $HOME.
  histories = {
    HISTFILE = ".local/state/bash/history";
    LESSHISTFILE = ".local/state/less/history";
    PYTHON_HISTORY = ".local/state/python/history";
    SQLITE_HISTORY = ".local/state/sqlite/history";
  };
in
{
  flake.nixosModules.desktop.environment.sessionVariables =
    mapAttrs (_: path: "$HOME/${path}") histories
    // {
      CARGO_HOME = "$HOME/.local/share/cargo";
    };

  # The tools write the files but do not create their directories.
  flake.homeModules.cli.files =
    histories |> mapAttrs' (_: path: nameValuePair (dirOf path) { type = "directory"; });
}
