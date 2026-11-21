{ lib, ... }:
let
  inherit (lib.attrsets)
    attrNames
    attrValues
    concatMapAttrs
    mapAttrs
    mapAttrsToList
    ;
  inherit (lib.lists) isList singleton;
  inherit (lib.meta) getExe;
  inherit (lib.strings)
    concatMapStringsSep
    concatStrings
    readFile
    replaceStrings
    ;
  inherit (lib.trivial) flip;
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    let
      # Session variables refer to these with POSIX syntax.
      variablesMap =
        {
          HOME = config.home.directory;
          USER = config.home.user;

          XDG_CACHE_HOME = config.home.xdg.cache.directory;
          XDG_CONFIG_HOME = config.home.xdg.config.directory;
          XDG_DATA_HOME = config.home.xdg.data.directory;
          XDG_STATE_HOME = config.home.xdg.state.directory;
        }
        |> concatMapAttrs (
          name: value: {
            "\$${name}" = value;
            "\${${name}}" = value;
          }
        );

      render = value: if isList value then concatMapStringsSep ":" toString value else toString value;

      nuVariables =
        config.environment.sessionVariables
        |> flip removeAttrs [
          "XDG_CONFIG_DIRS"
          "XDG_DATA_DIRS"
          "TERM"
        ]
        |> mapAttrs (
          _: value: replaceStrings (attrNames variablesMap) (attrValues variablesMap) (render value)
        )
        |> mapAttrsToList (
          name: value: /* nu */ ''
            $env.${name} = "${value}"
          ''
        )
        |> concatStrings;
    in
    {
      # Integrations of other features (direnv, zoxide, completions, aliases)
      # go to `programs.nushell.interactiveShellInit`, loaded after config.nu.
      programs.nushell.enable = true;

      # `programs.nushell` links every package's share/nushell; nh's vendor
      # autoload uses the deprecated positional completer and warns on every
      # shell start. carapace completes nh instead, as before.
      programs.nh.package = pkgs.symlinkJoin {
        name = "nh";
        paths = singleton pkgs.nh;
        postBuild = /* bash */ ''
          rm --recursive $out/share/nushell
        '';
        inherit (pkgs.nh) meta;
      };

      home.xdg.config.files."nushell/config.nu".text = nuVariables + readFile ./config.nu;

      programs.nushell.interactiveShellInit = /* nu */ ''
        alias c = clear
        alias e = ^$env.EDITOR
        alias y = yazi

        alias la = ls --all
        alias ll = ls --long
        alias lla = ls --long --all
        alias sl = ls

        alias cp = cp --recursive --verbose --progress
        alias mk = mkdir
        alias mv = mv --verbose
        alias rm = rm --recursive --verbose

        alias pstree = ${getExe pkgs.pstree} -g 3
        alias tree = ${getExe pkgs.eza} --tree --git-ignore --group-directories-first
      '';
    };
}
