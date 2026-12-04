{ config, lib, ... }:
let
  inherit (lib.meta) getExe';
in
{
  flake.homeModules.cli = config.flake.homeModules.nushell-prompt;
  flake.homeModules.nushell-prompt =
    { pkgs, ... }:
    {
      xdg.config.files."nushell/config.nu".text = /* nu */ ''
        do --env {
          use std null_device

          def prompt-header [
            --left-char: string
          ]: nothing -> string {
            let segments = [
              # EXIT CODE
              (do {
                let code = $env.LAST_EXIT_CODE

                if $code == 0 { return }

                let signal = if $code < 0 or ($code > 128 and $code < 256) { try {
                  ^${getExe' pkgs.coreutils "kill"} --list (if $code < 0 { 0 - $code } else { $code }) err> $null_device | str trim
                } }

                $"(ansi light_red_bold)(if ($signal | is-not-empty) { $"SIG($signal):" })($code)"
              })

              # COMMAND DURATION
              (($env.CMD_DURATION_MS | into int) * 1ms | if $in > 2sec { $"(ansi light_magenta_bold)($in)" })

              # BACKGROUND JOBS
              (job list | length | if $in > 0 { $"(ansi light_cyan_bold)jobs:($in)" })

              # NIX PACKAGES
              # What `nix shell` and the direnv environments put on PATH. Ghostty's
              # shell integration puts its own bin there in every shell.
              ($env.PATH
              | where $it != $env.GHOSTTY_BIN_DIR?
              | parse --regex "^/nix/store/[0-9a-z]{32}-(?<name>[^/]+?)(?:-(?<version>[0-9][^/-]*)(?:-[^/]+)?)?/bin/?$"
              | each {|package|
                let name = $package.name | str replace --regex "-(un)?wrapped$" ""
                $"($name)(if ($package.version | is-not-empty) { $":($package.version)" })"
              }
              | uniq
              | reverse
              | str join " "
              | if ($in | is-not-empty) { $"(ansi light_blue_bold)($in)" })
            ]
            | compact
            | each {|segment| $"┫(ansi reset)($segment)(ansi reset)(ansi light_yellow_bold)┣" }
            | str join "━"
            | $"(ansi light_yellow_bold)($left_char)($in)━(ansi reset)"

            let hostname = if ($env.SSH_CONNECTION? | is-not-empty) {
              let hostname = try {
                sys host | get hostname
              } catch {
                "remote"
              }

              $"(ansi light_green_bold)@($hostname)(ansi reset) "
            } else {
              ""
            }

            # Looked up on PATH so servers without `jujutsu` do not pull it in.
            let jj_workspace_root = try {
              jj --ignore-working-copy workspace root err> $null_device
            } catch {
              ""
            }

            # https://github.com/nushell/nushell/issues/16205
            #
            # Case insensitive filesystems strike again!
            let pwd = pwd | path expand

            let directory = if ($jj_workspace_root | is-not-empty) {
              let subpath = $pwd | path relative-to $jj_workspace_root
              let subpath = if ($subpath | is-not-empty) {
                $"(ansi magenta_bold) → (ansi reset)(ansi blue)($subpath)"
              }

              $"(ansi light_yellow_bold)($jj_workspace_root | path basename)($subpath)(ansi reset)"
            } else {
              let pwd = if ($pwd | str starts-with $env.HOME) {
                "~" | path join ($pwd | path relative-to $env.HOME)
              } else {
                $pwd
              }

              $"(ansi cyan)($pwd)(ansi reset)"
            }

            let readonly = ^${getExe' pkgs.coreutils "test"} -w $pwd
            | complete
            | if $in.exit_code != 0 { $" (ansi light_red_bold)[readonly](ansi reset)" } else { "" }

            $"($segments) ($hostname)($directory)($readonly)(char newline)"
          }

          $env.PROMPT_INDICATOR = $"(ansi light_yellow_bold)┃(ansi reset) "
          $env.PROMPT_INDICATOR_VI_NORMAL = $env.PROMPT_INDICATOR
          $env.PROMPT_INDICATOR_VI_INSERT = $env.PROMPT_INDICATOR
          $env.PROMPT_MULTILINE_INDICATOR = $env.PROMPT_INDICATOR
          $env.PROMPT_COMMAND = {||
            prompt-header --left-char "┏"
          }
          $env.PROMPT_COMMAND_RIGHT = {||
            # Read-only, and leaves no operation behind on every prompt.
            try {
              jj --ignore-working-copy --no-integrate-operation --quiet --color always log --no-graph --revisions @ --template '${/* jjtemplate */ ''
                separate(
                  " ",
                  if(empty, label("empty", "(empty)")),
                  if(!empty, separate(
                    " ",
                    label("diff modified", "Δ" ++ self.diff().files().len()),
                    label("diff added", "+" ++ self.diff().stat().total_added()),
                    label("diff removed", "−" ++ self.diff().stat().total_removed()),
                  )),
                  coalesce(
                    surround(
                      "\"",
                      "\"",
                      if(
                        description.first_line().substr(0, 24).starts_with(description.first_line()),
                        description.first_line().substr(0, 24),
                        description.first_line().substr(0, 23) ++ "…"
                      )
                    ),
                    label(if(empty, "empty"), description_placeholder)
                  ),
                  bookmarks.join(", "),
                  change_id.shortest(),
                  commit_id.shortest(),
                  if(conflict, label("conflict", "(conflict:" ++ self.conflicted_files().len() ++ ")")),
                  if(divergent, label("divergent prefix", "(divergent)")),
                  if(hidden, label("hidden prefix", "(hidden)")),
                )
              ''}' err> $null_device
            } catch {
              ""
            }
          }

          $env.TRANSIENT_PROMPT_INDICATOR = "  "
          $env.TRANSIENT_PROMPT_INDICATOR_VI_INSERT = $env.TRANSIENT_PROMPT_INDICATOR
          $env.TRANSIENT_PROMPT_INDICATOR_VI_NORMAL = $env.TRANSIENT_PROMPT_INDICATOR
          $env.TRANSIENT_PROMPT_MULTILINE_INDICATOR = $env.TRANSIENT_PROMPT_INDICATOR
          $env.TRANSIENT_PROMPT_COMMAND = {||
            prompt-header --left-char "━"
          }
          $env.TRANSIENT_PROMPT_COMMAND_RIGHT = $env.PROMPT_COMMAND_RIGHT
        }
      '';
    };
}
