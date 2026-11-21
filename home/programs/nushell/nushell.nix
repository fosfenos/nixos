{
  config,
  osConfig,
  pkgs,
  lib,
  ...
}:
let
  inherit (lib.attrsets)
    attrNames
    attrValues
    concatMapAttrs
    filterAttrs
    mapAttrs
    mapAttrsToList
    ;
  inherit (lib.meta) getExe;
  inherit (lib.trivial) const flip;
  inherit (lib.strings)
    concatStrings
    readFile
    replaceStrings
    ;
in
let
  variablesMap =
    {
      HOME = config.home.homeDirectory;
      USER = config.home.username;

      XDG_CACHE_HOME = config.xdg.cacheHome;
      XDG_CONFIG_HOME = config.xdg.configHome;
      XDG_DATA_HOME = config.xdg.dataHome;
      XDG_STATE_HOME = config.xdg.stateHome;
    }
    |> concatMapAttrs (
      name: value: {
        "\$${name}" = value;
        "\${${name}}" = value;
      }
    );

  nuVariables =
    osConfig.environment.sessionVariables
    |> flip removeAttrs [
      "XDG_CONFIG_DIRS"
      "XDG_DATA_DIRS"
      "EDITOR"
      "PAGER"
    ]
    |> mapAttrs (const <| replaceStrings (attrNames variablesMap) (attrValues variablesMap))
    |> filterAttrs (name: const <| name != "TERM");

  nuVariables' =
    nuVariables
    |> mapAttrsToList (
      name: value: /* nu */ ''
        $env.${name} = "${value}"
      ''
    )
    |> concatStrings;

  nuConfig = nuVariables' + readFile ./nushell.config.nu;
in
{
  programs.nushell = {
    enable = true;
    loadSessionVariables = true;

    extraConfig = nuConfig;

    # TRANSITIONAL: features declare aliases in NixOS `environment.shellAliases`.
    shellAliases =
      filterAttrs (_: alias: alias != null) osConfig.environment.shellAliases
      // {
      e = "^$env.EDITOR";

      y = "yazi";

      c = "clear";

      la = "ls --all";
      ll = "ls --long";
      lla = "ls --long --all";
      sl = "ls";

      cp = "cp --recursive --verbose --progress";
      mk = "mkdir";
      mv = "mv --verbose";
      rm = "rm --recursive --verbose";

      pstree = "${getExe pkgs.pstree} -g 3";
      tree = "${getExe pkgs.eza} --tree --git-ignore --group-directories-first";
    };
  };
}
