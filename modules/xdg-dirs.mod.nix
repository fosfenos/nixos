{ config, lib, ... }:
let
  inherit (lib.attrsets) mapAttrs mapAttrs' nameValuePair;

  # History files that tools would otherwise write straight into $HOME.
  histories = {
    HISTFILE = ".local/state/bash/history";
    LESSHISTFILE = ".local/state/less/history";
    NODE_REPL_HISTORY = ".local/state/node/history";
    PYTHON_HISTORY = ".local/state/python/history";
    SQLITE_HISTORY = ".local/state/sqlite/history";
  };
in
{
  flake.nixosModules.base = config.flake.nixosModules.xdg-dirs;
  flake.nixosModules.xdg-dirs.environment.sessionVariables =
    mapAttrs (_: path: "$HOME/${path}") histories
    // {
      # hjem only exports XDG_*_HOME when overridden from their defaults;
      # export them explicitly so tools that require the vars set follow XDG.
      XDG_CACHE_HOME = "$HOME/.cache";
      XDG_CONFIG_HOME = "$HOME/.config";
      XDG_DATA_HOME = "$HOME/.local/share";
      XDG_STATE_HOME = "$HOME/.local/state";

      ANDROID_USER_HOME = "$HOME/.local/share/android";
      CARGO_HOME = "$HOME/.local/share/cargo";
      GNUPGHOME = "$HOME/.local/share/gnupg";
      GOMODCACHE = "$HOME/.cache/go/mod";
      GOPATH = "$HOME/.local/share/go";
      GRADLE_USER_HOME = "$HOME/.local/share/gradle";
      INPUTRC = "$HOME/.config/readline/inputrc";
      PULSE_COOKIE = "$HOME/.config/pulse/cookie";
      RUSTUP_HOME = "$HOME/.local/share/rustup";
      WGETRC = "$HOME/.config/wgetrc";
      XCOMPOSECACHE = "$HOME/.cache/xcompose";
      _JAVA_OPTIONS = "-Djava.util.prefs.userRoot=$HOME/.config/java";
    };

  flake.homeModules.cli = config.flake.homeModules.xdg-dirs;
  # The tools write the files but do not create their directories.
  flake.homeModules.xdg-dirs = {
    files = histories |> mapAttrs' (_: path: nameValuePair (dirOf path) { type = "directory"; });

    xdg.config.files."pulse".type = "directory";
  };
}
