{ config, lib, ... }:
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
  inherit (lib.modules) mkMerge mkOrder;
  inherit (lib.strings)
    concatMapStringsSep
    concatStrings
    readFile
    replaceStrings
    toJSON
    ;
  inherit (lib.trivial) flip;
in
{
  flake.homeModules.cli = config.flake.homeModules.nushell;
  flake.homeModules.nushell =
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
      # Every feature of this folder adds its own fields; nushell merges them over its defaults.
      xdg.config.files."nushell/settings.nu".generator = settings: /* nu */ ''
        $env.config = $env.config | merge deep (r###'${toJSON settings}'### | from json)
      '';
      xdg.config.files."nushell/settings.nu".value = {
        history.file_format = "sqlite";
        history.isolation = false;
        history.max_size = 10 * 1000 * 1000;
        history.sync_on_enter = true;

        show_banner = false;

        rm.always_trash = false;

        recursion_limit = 100;

        edit_mode = "helix";
        cursor_shape.helix_insert = "line";
        cursor_shape.helix_normal = "block";
        cursor_shape.helix_select = "underscore";

        use_kitty_protocol = true;

        shell_integration.osc2 = true;
        shell_integration.osc7 = true;
        shell_integration.osc8 = true;
        shell_integration.osc9_9 = true;
        shell_integration.osc133 = true;
        shell_integration.osc633 = true;
        shell_integration.reset_application_mode = true;

        bracketed_paste = true;

        use_ansi_coloring = "auto";

        error_style = "fancy";

        highlight_resolved_externals = true;

        display_errors.exit_code = false;
        display_errors.termination_signal = true;

        footer_mode = 25;

        table.mode = "single";
        table.index_mode = "always";
        table.show_empty = true;
        table.padding.left = 1;
        table.padding.right = 1;
        table.trim.methodology = "wrapping";
        table.trim.wrapping_try_keep_words = true;
        table.trim.truncating_suffix = "...";
        table.header_on_separator = true;
        table.abbreviated_row_count = null;
        table.footer_inheritance = true;

        datetime_format.table = null;

        filesize.unit = "metric";
        filesize.show_unit = true;
        filesize.precision = 1;

        render_right_prompt_on_last_line = false;

        float_precision = 2;
      };

      # Features of this folder add their parts at the default order, after these.
      xdg.config.files."nushell/config.nu".text = mkMerge [
        (mkOrder 100 nuVariables)
        (mkOrder 200 /* nu */ ''
          source ${config.xdg.config.files."nushell/settings.nu".source}
        '')
        (mkOrder 300 <| readFile ./config.nu)
      ];
    };

  flake.nixosModules.desktop = config.flake.nixosModules.nushell;
  flake.nixosModules.nushell =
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
