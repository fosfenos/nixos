{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.attrsets) isAttrs;
  inherit (lib.lists) concatMap singleton unique;
  inherit (lib.meta) getExe getExe';
  inherit (lib.strings)
    concatMapStrings
    escapeShellArg
    makeBinPath
    removeSuffix
    ;

  # The agents' shell commands find these tools even where the user's PATH lacks them.
  # No compilers: projects bring their own toolchains through their environments.
  agentPath =
    pkgs:
    makeBinPath [
      pkgs.bfs
      pkgs.diffutils
      pkgs.file
      pkgs.findutils
      pkgs.gawk
      pkgs.gnused
      pkgs.gnutar
      pkgs.gzip
      pkgs.jq
      pkgs.ripgrep
      pkgs.ugrep
      pkgs.unzip
      pkgs.which
    ];

  withAgentPath =
    pkgs: package:
    pkgs.symlinkJoin {
      inherit (package) name meta;

      paths = singleton package;
      nativeBuildInputs = singleton pkgs.makeWrapper;

      postBuild = /* bash */ ''
        for binary in $out/bin/*; do
          wrapProgram "$binary" --suffix PATH : ${agentPath pkgs}
        done
      '';
    };

  # Shared by every agent; each one renders them in its own rule syntax.
  allowed.commands = [
    "rg*"
    "ls*"

    "jj bookmark list*"
    "jj config get*"
    "jj config list*"
    "jj config path*"
    "jj diff*"
    "jj evolog*"
    "jj file annotate*"
    "jj file list*"
    "jj file search*"
    "jj file show*"
    "jj file track*"
    "jj git colocation status*"
    "jj git remote list*"
    "jj git root*"
    "jj help*"
    "jj interdiff*"
    "jj log*"
    "jj op diff*"
    "jj op log*"
    "jj op show*"
    "jj operation diff*"
    "jj operation log*"
    "jj operation show*"
    "jj resolve --list"
    "jj root*"
    "jj show*"
    "jj sparse list*"
    "jj st*"
    "jj status*"
    "jj tag list*"
    "jj util completion*"
    "jj util config-schema*"
    "jj util markdown-help*"
    "jj version*"
    "jj workspace list*"
    "jj workspace root*"

    "gh auth status*"
    "gh cache list*"
    "gh gist list*"
    "gh gist view*"
    "gh issue list*"
    "gh issue status*"
    "gh issue view*"
    "gh label list*"
    "gh pr checks*"
    "gh pr diff*"
    "gh pr list*"
    "gh pr status*"
    "gh pr view*"
    "gh release list*"
    "gh release view*"
    "gh repo list*"
    "gh repo view*"
    "gh ruleset check*"
    "gh ruleset list*"
    "gh ruleset view*"
    "gh run list*"
    "gh run view*"
    "gh search *"
    "gh status*"
    "gh variable get*"
    "gh variable list*"
    "gh workflow list*"
    "gh workflow view*"

    "bazel aquery*"
    "bazel build*"
    "bazel cquery*"
    "bazel info*"
    "bazel query*"
    "bazel test*"
    "bazel version*"
    "buildifier*"

    "cargo clippy*"
    "cargo nextest*"
  ];

  # Absolute paths.
  allowed.paths = [
    "/etc/profiles"
    "/nix/store"
    "/run/current-system"
  ];

  # Each rule feeds every agent's deny list and the global instructions.
  forbidden.rules = [
    {
      commands = singleton "git*";
      justification = "Use `jj` for version control.";
    }
    {
      commands = singleton "cargo check*";
      justification = "Use `cargo clippy` instead of `cargo check`.";
    }
    {
      commands = singleton "cargo test*";
      justification = "Use `cargo nextest` instead of `cargo test`.";
    }
    {
      commands = [
        "find /nix/store"
        "find /nix/store *"
        "find /nix/store/"
        "find /nix/store/ *"
      ];
      justification = "Never `find` over the entire `/nix/store`. Search specific store paths obtained from the flake instead.";
    }
  ];

  instructions = concatMapStrings (instruction: "- ${instruction}\n") (
    [
      "Prefer nix3 commands over nix2 commands."
    ]
    ++ map ({ justification, ... }: justification) forbidden.rules
  );
in
{
  unfree = [
    "antigravity-cli"
    "claude-code"
  ];

  flake.homeModules.desktop = config.flake.homeModules.slop;
  flake.homeModules.slop.imports = [
    config.flake.homeModules.antigravity
    config.flake.homeModules.claude-code
    config.flake.homeModules.autolith
  ];

  # ANTIGRAVITY
  flake.homeModules.antigravity =
    { config, pkgs, ... }:
    let
      directory = "${config.xdg.config.directory}/antigravity";

      # Antigravity matches a bare command prefix, not a glob.
      toRule = command: "command(${removeSuffix " " (removeSuffix "*" command)})";
    in
    {
      packages =
        singleton
        <| pkgs.runCommand "agy" { nativeBuildInputs = singleton pkgs.makeWrapper; } /* bash */ ''
          makeWrapper ${getExe' pkgs.antigravity-cli "agy"} "$out/bin/agy" \
            --suffix PATH : ${agentPath pkgs} \
            --set AGY_CLI_DISABLE_AUTO_UPDATE true \
            --set ANTIGRAVITY_GEMINI_DIR ${escapeShellArg directory} \
            --set ANTIGRAVITY_APP_DATA_DIR ${escapeShellArg "${directory}/antigravity-cli"} \
            --run ${
              escapeShellArg /* bash */ ''
                case "''${1-}" in
                  agentapi|multicall|plugin-cli) ;;
                  *) set -- ${escapeShellArg "--gemini_dir=${directory}"} "$@" ;;
                esac
              ''
            }
        '';

      # Copied, not linked: the CLI rewrites settings.json when preferences change.
      xdg.config.files."antigravity/antigravity-cli/settings.json" = {
        type = "copy";
        source = (pkgs.formats.json { }).generate "antigravity-settings.json" {
          "$schema" = "https://antigravity.google/schemas/v1/settings.json";

          altScreenMode = "always";
          pickerGrouping = "grouped";

          agentMode = "auto";

          permissions.allow =
            unique (map toRule allowed.commands) ++ map (path: "read_file(${path})") allowed.paths;
          permissions.deny = unique (concatMap ({ commands, ... }: map toRule commands) forbidden.rules);

          verbosity = "high";
          useTerminalCursor = true;

          historySize = -1; # Keep it all.

          # Telemetry consent lives in the Google account: disable it once through /config.
          showFeedbackSurvey = false;
          showTips = false;
          useG1Credits = false;
        };
      };

      xdg.config.files."antigravity/config/rules/global.md".text = /* markdown */ ''
        ---
        trigger: always_on
        ---
        ${instructions}'';
    };

  # CLAUDE CODE
  flake.homeModules.claude-code =
    { config, pkgs, ... }:
    let
      jj = getExe pkgs.jujutsu;

      statusLine = pkgs.writers.writeNuBin "claude-code-statusline" /* nu */ ''
        def format-duration [ms: int] {
          let total_s = $ms // 1000
          let h = $total_s // 3600
          let m = ($total_s mod 3600) // 60
          let s = $total_s mod 60
          if $h > 0 {
            $"($h)h($m | fill --alignment right --width 2 --character '0')m($s | fill --alignment right --width 2 --character '0')s"
          } else if $m > 0 {
            $"($m)m($s | fill --alignment right --width 2 --character '0')s"
          } else {
            $"($s)s"
          }
        }

        def color-for-pct [pct: number] {
          let pct_int = $pct | math floor | into int
          if $pct_int >= 80 {
            "\e[31m"
          } else if $pct_int >= 50 {
            "\e[33m"
          } else {
            "\e[32m"
          }
        }

        def format-rate-limits [input: record] {
          let session_pct = try { $input | get rate_limits.five_hour.used_percentage } catch { null }
          let week_pct = try { $input | get rate_limits.seven_day.used_percentage } catch { null }

          let session_part = if $session_pct != null {
            let c = color-for-pct $session_pct
            let v = $session_pct | math round --precision 0 | into int
            $"session: ($c)($v)%\e[0m"
          } else { "" }
          let week_part = if $week_pct != null {
            let c = color-for-pct $week_pct
            let v = $week_pct | math round --precision 0 | into int
            $"week: ($c)($v)%\e[0m"
          } else { "" }

          [$session_part $week_part] | where {|x| $x | is-not-empty} | str join " "
        }

        def get-jj-info [] {
          # --ignore-working-copy so a killed render cannot leave the working
          # copy stale; a single invocation fetches every field.
          let result = (
            ^${jj} --ignore-working-copy log --revisions @ --no-graph
              --template 'bookmarks.map(|b| b.name()).join(", ") ++ "\t" ++ change_id.shortest(8) ++ "\t" ++ if(empty, "true", "false") ++ "\t" ++ if(conflict, "true", "false")'
            | complete
          )
          if $result.exit_code != 0 { return "" }

          let fields = ($result.stdout | str trim --right --char (char newline) | split row "\t")
          let bookmark = ($fields | get --optional 0 | default "")
          let change = ($fields | get --optional 1 | default "")
          let dirty = if ($fields | get --optional 2 | default "true") == "false" { "*" } else { "" }
          let conflict_marker = if ($fields | get --optional 3 | default "false") == "true" { " \e[31m!conflict\e[0m" } else { "" }

          let ref_part = if ($bookmark | is-not-empty) {
            $" | \e[36m($bookmark)($dirty)\e[0m"
          } else if ($change | is-not-empty) {
            $" | \e[35m($change)($dirty)\e[0m"
          } else { "" }

          $"($ref_part)($conflict_marker)"
        }

        def format-tokens [n: int] {
          if $n >= 1_000_000 {
            $"($n / 1_000_000.0 | math round --precision 1)M"
          } else if $n >= 1_000 {
            $"($n / 1_000.0 | math round --precision 1)k"
          } else {
            $"($n)"
          }
        }

        def shorten-path [path: string] {
          let home = ($env.HOME? | default "")
          let display = if ($home | is-not-empty) and ($path | str starts-with $home) {
            let rel = ($path | str replace $home "" | str trim --left --char '/')
            $"~/($rel)"
          } else {
            $path
          }
          let parts = ($display | split row "/")
          if ($parts | length) <= 5 {
            $display
          } else {
            $"…/($parts | last 5 | str join '/')"
          }
        }

        def format-cwd [dir: string] {
          if ($dir | is-empty) { return "" }
          let jj_root = try { do { cd $dir; ^${jj} --ignore-working-copy workspace root } | complete } catch { { exit_code: 1, stdout: "" } }
          if $jj_root.exit_code == 0 {
            let root = ($jj_root.stdout | str trim)
            let base = (shorten-path $root)
            let subpath = if ($dir | str starts-with $root) {
              $dir | str replace $root "" | str trim --left --char '/'
            } else { "" }
            if ($subpath | is-not-empty) {
              $"\e[36m($base)\e[0m → \e[34m($subpath)\e[0m"
            } else {
              $"\e[36m($base)\e[0m"
            }
          } else {
            shorten-path $dir
          }
        }

        def main [] {
          let input = ($in | from json)

          let usage_info = format-rate-limits $input

          let model_name = ($input | get model?.display_name? | default ($input | get model?.id? | default "unknown"))
          let used_pct = ($input | get context_window?.used_percentage? | default null)
          let total_cost = ($input | get cost?.total_cost_usd? | default 0)
          let total_input = ($input | get context_window?.s_in? | default ($input | get context_window?.total_input_tokens? | default 0))
          let total_output = ($input | get context_window?.s_out? | default ($input | get context_window?.total_output_tokens? | default 0))
          let duration_ms = ($input | get cost?.total_duration_ms? | default 0)
          let api_duration_ms = ($input | get cost?.total_api_duration_ms? | default 0)
          let lines_added = ($input | get cost?.total_lines_added? | default 0)
          let lines_removed = ($input | get cost?.total_lines_removed? | default 0)
          let exceeds_200k = ($input | get exceeds_200k_tokens? | default false)

          let cache_read = ($input | get context_window?.cache_read_tokens? | default 0)
          let cache_create = ($input | get context_window?.cache_creation_tokens? | default 0)

          let in_display = (format-tokens ($total_input | into int))
          let out_display = (format-tokens ($total_output | into int))
          let tok_display = $"($in_display)/($out_display)"

          let cache_total = $cache_read + $cache_create
          let cache_display = if $cache_total > 0 {
            let cache_pct = ($cache_read * 100 / $cache_total | math round --precision 0 | into int)
            let cache_color = if $cache_pct >= 70 {
              "\e[32m"
            } else if $cache_pct >= 40 {
              "\e[33m"
            } else {
              "\e[31m"
            }
            $" cache:($cache_color)($cache_pct)%\e[0m"
          } else { "" }

          let context_display = if $used_pct != null {
            let color = color-for-pct $used_pct
            let pct_str = $used_pct | math round --precision 1
            $"($color)($pct_str)%\e[0m"
          } else { "--" }

          let cost_cents = ($total_cost * 100 | math round | into int)
          let cost_dollars = $cost_cents // 100
          let cost_frac = ($cost_cents mod 100 | math abs | into string | fill --alignment right --width 2 --character '0')
          let cost_display = $"$($cost_dollars).($cost_frac)"
          let elapsed_display = (format-duration ($duration_ms | into int))
          let wait_display = (format-duration ($api_duration_ms | into int))
          let churn_display = $"\e[32m+($lines_added)\e[0m/\e[31m-($lines_removed)\e[0m"
          let marker_200k = if $exceeds_200k { " | \e[31m!200k\e[0m" } else { "" }

          let cwd_raw = ($input | get workspace?.current_dir? | default "")
          let cwd_display = if ($cwd_raw | is-not-empty) {
            let formatted = (format-cwd $cwd_raw)
            $" | ($formatted)"
          } else { "" }
          let jj_info = get-jj-info
          let quota_section = if ($usage_info | is-not-empty) {
            " | (usage) " + $usage_info
          } else { "" }

          print --no-newline $"($model_name) | Ctx: ($context_display) | ($tok_display)($cache_display) | ($cost_display) | t:($elapsed_display) w:($wait_display) | ($churn_display)($marker_200k)($jj_info)($quota_section)($cwd_display)"
        }
      '';
    in
    {
      environment.sessionVariables.CLAUDE_CONFIG_DIR = "${config.xdg.config.directory}/claude-code";

      packages = singleton <| withAgentPath pkgs pkgs.claude-code;

      xdg.config.files."claude-code/CLAUDE.md".text = instructions;

      # Copied, not linked: Claude Code rewrites settings.json on changes.
      xdg.config.files."claude-code/settings.json" = {
        type = "copy";
        source = (pkgs.formats.json { }).generate "claude-code-settings.json" {
          "$schema" = "https://json.schemastore.org/claude-code-settings.json";

          cleanupPeriodDays = 365 * 1000;

          # Double slash: absolute filesystem path in Claude Code permission rules.
          permissions.allow =
            map (command: "Bash(${command})") allowed.commands
            ++ map (path: "Read(/${path}/**)") allowed.paths
            ++ [
              "Glob"
              "Grep"
              "LSP"
              "WebFetch"
              "WebSearch"
              "TaskCreate"
              "TaskUpdate"
              "TaskGet"
              "TaskList"
              "TaskOutput"
              "TaskStop"
            ];
          permissions.deny = concatMap (
            { commands, ... }: map (command: "Bash(${command})") commands
          ) forbidden.rules;

          # BETTER
          alwaysThinkingEnabled = true;
          env.CLAUDE_CODE_DISABLE_ADAPTIVE_THINKING = "1";
          env.CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1";
          env.DISABLE_AUTO_COMPACT = "1";
          env.ENABLE_TOOL_SEARCH = "auto:5";
          env.MAX_THINKING_TOKENS = "31999";

          # LESS
          skipWebFetchPreflight = true;
          env.CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY = "1";
          env.DISABLE_AUTOUPDATER = "1";
          env.DISABLE_ERROR_REPORTING = "1";
          env.DISABLE_INSTALLATION_CHECKS = "1";
          env.DISABLE_TELEMETRY = "1";

          # UNDOCUMENTED
          env.CLAUDE_BASH_NO_LOGIN = "1";
          env.CLAUDE_CODE_EAGER_FLUSH = "1";
          env.CLAUDE_CODE_FORCE_GLOBAL_CACHE = "1";
          env.CLAUDE_CODE_HIDE_ACCOUNT_INFO = "1";
          env.CLAUDE_CODE_MAX_TOOL_USE_CONCURRENCY = "20";
          env.CLAUDE_CODE_PLAN_V2_AGENT_COUNT = "5";
          env.CLAUDE_CODE_PLAN_V2_EXPLORE_AGENT_COUNT = "5";
          env.ENABLE_MCP_LARGE_OUTPUT_FILES = "1";

          # TOOLS
          hooks.WorktreeCreate = singleton {
            hooks = singleton {
              type = "command";
              command = /* bash */ ''${jj} workspace add "$(${getExe pkgs.jq} --raw-output '.name')"'';
            };
          };
          hooks.WorktreeRemove = singleton {
            hooks = singleton {
              type = "command";
              command = /* bash */ ''${jj} workspace forget "$(${getExe pkgs.jq} --raw-output '.worktree_path')"'';
            };
          };

          enabledPlugins."clangd-lsp@claude-plugins-official" = true;
          enabledPlugins."code-review@claude-plugins-official" = true;
          enabledPlugins."code-simplifier@claude-plugins-official" = true;
          enabledPlugins."ralph-loop@claude-plugins-official" = true;
          enabledPlugins."rust-analyzer-lsp@claude-plugins-official" = true;

          # VISUAL
          attribution.commit = "";
          attribution.pr = "";

          env.CLAUDE_CODE_DISABLE_TERMINAL_TITLE = "1";
          env.DISABLE_COST_WARNINGS = "1";

          statusLine.type = "command";
          statusLine.command = getExe statusLine;
        };
      };
    };

  # AUTOLITH
  # Built against our own nixpkgs instead of upstream's pinned one: a single
  # nixpkgs in the closure, and no third-party binary cache to trust.
  flake.homeModules.autolith =
    { pkgs, ... }:
    let
      autolith = import "${inputs.autolith}/nix/package.nix" {
        inherit (inputs.autolith.inputs) defingerprinter;
        src = inputs.autolith;

        pkgs = pkgs // {
          # WORKAROUND: Upstream strips pkgs.gitMinimal with a postInstall that
          # removes $out/bin/git-jump, which no longer exists without
          # perlSupport in newer nixpkgs. Reuse our cached pkgs.gitMinimal
          # directly instead of rebuilding a stripped copy from source.
          gitMinimal = pkgs.gitMinimal // {
            override =
              _:
              pkgs.gitMinimal
              // {
                overrideAttrs = _: pkgs.gitMinimal;
              };
          };

          # WORKAROUND: Upstream's fff-c build does not include libgit2 in
          # buildInputs, which fails under nixpkgs' rustPlatform
          # (LIBGIT2_NO_VENDOR=1). Wrap callPackage since pkgs.callPackage
          # closes over the unextended pkgs rather than a shallow override.
          callPackage =
            fn: args:
            let
              drv = pkgs.callPackage fn args;
            in
            if isAttrs drv && drv.pname or null == "fff-c" then
              drv.overrideAttrs (old: {
                buildInputs = (old.buildInputs or [ ]) ++ singleton pkgs.libgit2;
              })
            else
              drv;
        };
      };
    in
    {
      packages = singleton <| withAgentPath pkgs autolith;
    };
}
