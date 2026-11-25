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
  flake.homeModules.cli =
    { config, osConfig, ... }:
    let
      # Session variables refer to these with POSIX syntax.
      variablesMap =
        {
          HOME = config.directory;
          USER = config.user;

          XDG_CACHE_HOME = config.xdg.cache.directory;
          XDG_CONFIG_HOME = config.xdg.config.directory;
          XDG_DATA_HOME = config.xdg.data.directory;
          XDG_STATE_HOME = config.xdg.state.directory;
        }
        |> concatMapAttrs (
          name: value: {
            "\$${name}" = value;
            "\${${name}}" = value;
          }
        );

      render = value: if isList value then concatMapStringsSep ":" toString value else toString value;

      # The system's session variables, then this user's.
      nuVariables =
        osConfig.environment.sessionVariables // config.environment.sessionVariables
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
      xdg.config.files."nushell/config.nu".text = nuVariables + readFile ./config.nu;

      xdg.data.files."nushell/vendor/autoload/ssh.nu".text = /* nu */ ''
        export module ghostty { }
      '';
    };

  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      programs.nushell.enable = true;

      # nh's vendor autoload uses a deprecated completer and warns on every shell.
      programs.nh.package = pkgs.symlinkJoin {
        name = "nh";
        paths = singleton pkgs.nh;
        postBuild = /* bash */ ''
          rm --recursive $out/share/nushell
        '';
        inherit (pkgs.nh) meta;
      };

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
