{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.modules) mkAfter mkMerge mkOrder;
  inherit (lib.strings) makeBinPath;
in
{
  flake.homeModules.desktop = config.flake.homeModules.nushell-completions;
  flake.homeModules.nushell-completions =
    {
      config,
      osConfig,
      pkgs,
      ...
    }:
    let
      completionSources = pkgs.buildEnv {
        name = "completion-sources";
        paths = config.packages ++ osConfig.environment.systemPackages;
        extraOutputsToInstall = [
          "out"
          "man"
        ];
        pathsToLink = [
          "/bin"
          "/share/fish/vendor_completions.d"
          "/share/zsh/site-functions"
          "/share/man"
          "/share/nushell/vendor/autoload"
        ];
        ignoreCollisions = true;
      };

      completions = pkgs.stdenvNoCC.mkDerivation {
        name = "completions.nu";

        PATH = makeBinPath [
          pkgs.carapace
          pkgs.fish
          pkgs.zsh
          pkgs.mandoc
        ];

        XDG_DATA_DIRS = "${completionSources}/share";
        FPATH = "${completionSources}/share/zsh/site-functions:${pkgs.zsh}/share/zsh/${pkgs.zsh.version}/functions";
        MANPATH = "${completionSources}/share/man";

        args = [ ];
        realBuilder = pkgs.writers.writeNu "generate-completions.nu" /* nu */ ''
          use std assert

          let scratch = $env.TMPDIR? | default (pwd)
          $env.HOME = $scratch
          $env.XDG_CONFIG_HOME = $scratch
          $env.XDG_CACHE_HOME = $scratch

          let excluded = do {
            let builtins = scope commands
            | each { get name | split row " " | first }

            let native = glob "${completionSources}/share/nushell/vendor/autoload/**/*.nu"
            | each --flatten { open --raw $in | parse --regex '(?m)^(?:export\s+)?extern\s+"?(?<name>[^"\s\[]+)' | get name }

            [ ...$builtins ...$native ] | uniq
          }

          ls "${completionSources}/bin"
          | each { get name | path basename }
          | where { $in not-in $excluded }
          | sort
          | par-each --keep-order {|command|
            for source in [ carapace fish zsh man ] {
              try { generate completions $command --source $source }
              | if ($in | is-not-empty) { return $in }
            }
          }
          | compact
          | str join "\n\n"
          | save $env.out

          assert (nu-check --debug $env.out)
        '';
      };
    in
    {
      environment.sessionVariables.CARAPACE_BRIDGES = "carapace";

      packages = singleton pkgs.carapace;

      xdg.config.files."nushell/settings.nu".value = {
        completions.algorithm = "substring";
        completions.sort = "smart";
        completions.case_sensitive = false;
        completions.quick = true;
        completions.partial = true;
        completions.use_ls_colors = true;
      };

      xdg.config.files."nushell/config.nu".text = mkMerge [
        (mkOrder 350 "source ${completions}")

        # After the prompt: the menus reuse its indicator as their marker.
        (mkAfter /* nu */ ''
          let menus = [
            {
              name: completion_menu
              only_buffer_difference: false
              marker: $env.PROMPT_INDICATOR
              type: {
                layout: ide
                min_completion_width: 0
                max_completion_width: 150
                max_completion_height: 25
                padding: 0
                border: false
                cursor_offset: 0
                description_mode: "prefer_right"
                min_description_width: 0
                max_description_width: 50
                max_description_height: 10
                description_offset: 1
                correct_cursor_pos: true
              }
              style: {
                text: white
                selected_text: white_reverse
                description_text: yellow
                match_text: { attr: u }
                selected_match_text: { attr: ur }
              }
            }
            {
              name: history_menu
              only_buffer_difference: true
              marker: $env.PROMPT_INDICATOR
              type: {
                layout: list
                page_size: 10
              }
              style: {
                text: white
                selected_text: white_reverse
              }
            }
          ]

          $env.config.menus = $env.config.menus
          | where name not-in ($menus | get name)
          | append $menus

          $env.config.completions.external.completer = {|place|
            ^${getExe pkgs.carapace} $place.command.0 nushell ...$place.command | from json
          }
        '')
      ];
    };
}
