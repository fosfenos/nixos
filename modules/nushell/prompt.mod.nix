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

          $env.config.hooks.pre_prompt ++= [{||
            let cwd = pwd | path expand
            let jj_workspace_root = generate {|directory|
              $directory
              | path dirname
              | if $in != $directory { { out: $directory, next: $in } } else { { out: $directory } }
            } $cwd
            | where { path join ".jj" | path exists }
            | get --optional 0

            let segments = [
              # EXIT CODE
              (do {
                let code = $ans.exit_code? | default 0

                if $code == 0 { return }

                let signal = if $code < 0 or ($code > 128 and $code < 256) { try {
                  ^${getExe' pkgs.coreutils "kill"} --list (if $code < 0 { 0 - $code } else { $code }) err> $null_device | str trim
                } }

                $"(ansi light_red_bold)(if ($signal | is-not-empty) { $"SIG($signal):" })($code)"
              })

              # COMMAND DURATION
              ($ans.duration?
              | default 0sec
              | if $in > 2sec { $"(ansi light_magenta_bold)($in)" })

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

            let body = [
              # HOSTNAME
              (if ($env.SSH_CONNECTION? | is-not-empty) {
                let hostname = try {
                  sys host | get hostname
                } catch {
                  "remote"
                }

                $"(ansi light_green_bold)@($hostname)"
              })

              # DIRECTORY
              (do {
                def relatify [path: path]: nothing -> string {
                  try {
                    "~" | path join ($path | path relative-to $nu.home-dir)
                  } catch {
                    $path
                  }
                }

                if ($jj_workspace_root | is-empty) { return $"(ansi cyan)(relatify $cwd)" }

                let subpath = $cwd | path relative-to $jj_workspace_root
                let subpath = if ($subpath | is-not-empty) {
                  $"(ansi magenta_bold) → (ansi reset)(ansi blue)($subpath)"
                }

                $"(ansi light_yellow_bold)($jj_workspace_root | path basename)($subpath)"
              })

              # DIRECTORY ACCESS
              (^${getExe' pkgs.coreutils "test"} -w $cwd
              | complete
              | if $in.exit_code != 0 { $"(ansi reset)(ansi light_red_bold)[readonly]" })
            ]
            | compact
            | str join $"(ansi reset) "
            | $" ($in)(ansi reset)"

            let right = if ($jj_workspace_root | is-not-empty) {
              try {
                # Looked up on PATH so servers without `jujutsu` do not pull it in.
                ^jj --ignore-working-copy --no-integrate-operation --quiet --color always log --no-graph --revisions @ --template '${/* jjtemplate */ ''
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
            } | default ""

            $env.__prompt = {
              normal: $"(ansi light_yellow_bold)┏($segments)━(ansi reset)($body)(char newline)"
              transient: $"(ansi light_yellow_bold)━($segments)━(ansi reset)($body)(char newline)"
              right: $right
            }
          }]

          $env.PROMPT_INDICATOR = $"(ansi light_yellow_bold)┃(ansi reset) "
          $env.PROMPT_INDICATOR_VI_NORMAL = $env.PROMPT_INDICATOR
          $env.PROMPT_INDICATOR_VI_INSERT = $env.PROMPT_INDICATOR
          $env.PROMPT_MULTILINE_INDICATOR = $env.PROMPT_INDICATOR
          $env.PROMPT_COMMAND = {|| $env.__prompt?.normal? | default "" }
          $env.PROMPT_COMMAND_RIGHT = {|| $env.__prompt?.right? | default "" }

          $env.TRANSIENT_PROMPT_INDICATOR = "  "
          $env.TRANSIENT_PROMPT_INDICATOR_VI_INSERT = $env.TRANSIENT_PROMPT_INDICATOR
          $env.TRANSIENT_PROMPT_INDICATOR_VI_NORMAL = $env.TRANSIENT_PROMPT_INDICATOR
          $env.TRANSIENT_PROMPT_MULTILINE_INDICATOR = $env.TRANSIENT_PROMPT_INDICATOR
          $env.TRANSIENT_PROMPT_COMMAND = {|| $env.__prompt?.transient? | default "" }
          $env.TRANSIENT_PROMPT_COMMAND_RIGHT = {|| $env.__prompt?.right? | default "" }
        }
      '';
    };
}
