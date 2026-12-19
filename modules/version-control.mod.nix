{ config, lib, ... }:
let
  inherit (lib.generators) toGitINI toJSON toYAML;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.modules) mkDefault;
in
{
  flake.homeModules.desktop = config.flake.homeModules.version-control;
  flake.homeModules.version-control.imports = [
    config.flake.homeModules.git
    config.flake.homeModules.jujutsu
    config.flake.homeModules.difftastic
    config.flake.homeModules.watchman
  ];

  # GIT
  flake.homeModules.git =
    { pkgs, ... }:
    {
      packages = [
        pkgs.gh
        pkgs.gitMinimal
      ];

      xdg.config.files."gh/config.yml".text = toYAML { } {
        git_protocol = "ssh";
        version = 1;
      };

      # Other features (e.g. difftastic) add to `value`.
      xdg.config.files."git/config" = {
        generator = toGitINI;
        value = {
          user.name = "andi";
          user.email = "ti.chiamo.ti.chiamo.chimera@gmail.com";

          credential."https://github.com".helper = "!${getExe pkgs.gh} auth git-credential";

          fetch.fsckObjects = true;
          receive.fsckObjects = true;
          transfer.fsckObjects = true;

          url."ssh://git@github.com/".pushInsteadOf = "https://github.com/";
        };
      };
    };

  # JUJUTSU
  flake.homeModules.jujutsu =
    { config, pkgs, ... }:
    let
      jj = getExe pkgs.jujutsu;
      gh = getExe pkgs.gh;
    in
    {
      packages = [
        pkgs.jjui
        pkgs.jujutsu
        pkgs.mergiraf
      ];

      # Create a directory, cd into it and initialize version control.
      xdg.config.files."nushell/config.nu".text = /* nu */ ''
        def --env mcg [path: path]: nothing -> nothing {
          mkdir $path
          cd $path
          ^${jj} git init
        }
      '';

      # Other features (e.g. difftastic, watchman) add to `value`.
      xdg.config.files."jj/config.toml".generator = (pkgs.formats.toml { }).generate "config.toml";
      xdg.config.files."jj/config.toml".value = {
        inherit (config.xdg.config.files."git/config".value) user;

        aliases.".." = [
          "edit"
          "@-"
        ];
        aliases.",," = [
          "edit"
          "@+"
        ];

        aliases.f = [
          "git"
          "fetch"
        ];

        aliases.p = [
          "git"
          "push"
        ];

        aliases.cl = [
          "git"
          "clone"
        ];

        aliases.i = [
          "git"
          "init"
        ];

        aliases.a = singleton "abandon";

        aliases.c = singleton "commit";
        aliases.ci = [
          "commit"
          "--interactive"
        ];

        aliases.d = singleton "diff";

        aliases.e = singleton "edit";

        aliases.l = singleton "log";
        aliases.la = [
          "log"
          "--revisions"
          "::"
        ];

        aliases.r = singleton "rebase";

        aliases.res = singleton "resolve";

        aliases.resa = singleton "resolve-ast";
        aliases.resolve-ast = [
          "resolve"
          "--tool"
          "mergiraf"
        ];

        merge-tools.mergiraf.program = getExe pkgs.mergiraf;

        aliases.s = singleton "squash";
        aliases.si = [
          "squash"
          "--interactive"
        ];

        aliases.sh = singleton "show";

        aliases.u = singleton "undo";

        aliases.open = [
          "util"
          "exec"
          "--"
          (
            getExe
            <| pkgs.writers.writeNuBin "jj-open" /* nu */ ''
              def resolve-revision [revision: string] {
                do { ^${jj} --ignore-working-copy --no-integrate-operation log --no-graph --template commit_id --revisions $revision }
                | complete
                | if $in.exit_code == 0 { $in.stdout }
              }

              def resolve-revision-in [--remote: any, symbol: string] {
                [(if $remote != null { $"($symbol)@($remote)" }) $symbol]
                | compact
                | where {|candidate| resolve-revision $candidate | is-not-empty }
                | get --optional 0
              }

              # Open a GitHub/Forgejo/etc URL locally, cloning the project into XDG_PROJECTS_DIR by default.
              def main [
                --at: path = "${
                  config.xdg.config.files."user-dirs.dirs".value.XDG_PROJECTS_DIR
                }" # Directory the repository will be cloned into.
                url: string # URL to the file to open.
              ] {
                let span = (metadata $url).span
                let url = $url | url parse

                # PARSE
                let target = match ($url.path | split row "/" | where { is-not-empty }) {
                  [$owner, $repository] => {
                    owner: $owner,
                    repository: $repository,
                    revision: "@",
                    file: "."
                  }

                  # <owner>/<repository>/{blob,tree}/<revision>/<file>
                  [$owner, $repository, _, $revision, ..$file] => {
                    owner: $owner
                    repository: $repository
                    revision: $'"($revision)"'
                    file: ($file | path join | default "." --empty)
                  }

                  _ => {
                    error make {
                      msg: "not a repository url"
                      label: {
                        text: "expected <owner>/<repository>"
                        span: $span
                      }
                    }
                  }
                }
                | insert line ($url.fragment | parse --regex 'L(?<line>\d+)' | get --optional line.0)

                let repository_url = {
                  scheme: $url.scheme
                  host: $url.host
                  path: $"/($target.owner)/($target.repository)"
                }
                | url join

                # CLONE
                do --env {
                  let destination = $at | path join $target.repository

                  if not ($destination | path exists) {
                    ^${jj} git clone $repository_url $destination
                  }

                  cd $destination
                }

                # RESOLVE REMOTE
                let remote = do {
                  let existing = ^${jj} git remote list
                  | lines
                  | parse "{name} {url}"
                  | where {|remote| $remote.url | str replace --regex '\.git$' "" | str ends-with $"($target.owner)/($target.repository)" }
                  | get --optional name.0

                  if $existing != null {
                    return $existing
                  }

                  # Repository is a fork/upstream of the one on disk,
                  # so add it as a remote named after its owner.
                  ^${jj} git remote add $target.owner $repository_url
                  $target.owner
                }

                # RESOLVE SYMBOL
                let symbol = do {
                  let symbol = resolve-revision-in --remote $remote $target.revision

                  if $symbol != null {
                    return $symbol
                  }

                  ^${jj} git fetch --remote $remote
                  let symbol = resolve-revision-in --remote $remote $target.revision

                  if $symbol == null {
                    error make {
                      msg: $"unknown revision: ($target.revision)"
                      label: {
                        text: "from here"
                        span: $span
                      }
                    }
                  }

                  $symbol
                }

                # CHECKOUT
                if (resolve-revision $"($symbol) & @ | ($symbol) & @-" | is-empty) {
                  # Create a fresh revision and make it the workspace
                  # if the revision to open is not current or the parent.
                  ^${jj} new $symbol
                }

                # EDIT
                exec $env.EDITOR (match $target.line {
                  null => $target.file
                  $line => $"($target.file):($line)"
                })
              }
            ''
          )
        ];

        aliases.fork = [
          "util"
          "exec"
          "--"
          (
            getExe
            <| pkgs.writers.writeNuBin "jj-fork" /* nu */ ''
              ^${gh} repo fork --remote
              ^${gh} repo set-default upstream

              let trunk = ^${jj} --ignore-working-copy config get 'revset-aliases."trunk()"' | str trim
              ^${jj} --ignore-working-copy config set --repo 'revset-aliases."trunk()"' ($trunk | str replace "origin" "upstream")

              ^${jj} git fetch

              ^${jj} bookmark track ($trunk | split row "@" | first) --remote upstream
              ^${jj} bookmark track ($trunk | split row "@" | first) --remote origin
            ''
          )
        ];

        revsets.bookmark-advance-from = /* jjrevset */ ''
          coalesce(
            heads(::to & bookmarks() & ~immutable()),
            heads(::to & bookmarks()),
          )
        '';

        revsets.bookmark-advance-to = /* jjrevset */ ''
          heads(::@ & mutable() & ~description(exact:"") & (~empty() | merges()))
        '';

        revsets.log = /* jjrevset */ ''
          present(@) | present(trunk()) | ancestors(remote_bookmarks().. | @.., 8)
        '';

        ui.default-command = "log";

        ui.diff-editor = ":builtin";
        ui.pager = [
          (getExe pkgs.bash)
          "-c"
          "exec \${PAGER:-less}"
        ];

        ui.conflict-marker-style = "snapshot";
        ui.graph.style = "curved";

        templates.draft_commit_description = /* jjtemplate */ ''
          concat(
            coalesce(description, "\n"),
            surround(
              "\nJJ: This commit contains the following changes:\n", "",
              indent("JJ:     ", diff.stat(72)),
            ),
            "\nJJ: ignore-rest\n",
            diff.git(),
          )
        '';

        templates.git_push_bookmark = /* jjtemplate */ ''
          "quimera/change-" ++ change_id.short()
        '';

        remotes."*" = {
          auto-track-bookmarks = "quimera/*";
          push-new-bookmarks = true;
        };

        git.fetch = [
          "origin"
          "upstream"
        ];
        git.push = [
          "origin"
          "mirror"
        ];
        revsets.git-sign-on-push = "~signed() & mine()";

        signing.backend = "ssh";
        signing.behavior = "drop"; # To not error on leftover signatures from the past.
        signing.key = "${config.directory}/.ssh/andi-git.pub";
      };
    };

  # DIFFTASTIC
  flake.homeModules.difftastic =
    { pkgs, ... }:
    let
      difft = pkgs.writeShellScriptBin "difft" /* bash */ ''
        exec ${getExe pkgs.difftastic} --background dark "$@"
      '';
    in
    {
      packages = singleton difft;

      # GIT INTEGRATION
      xdg.config.files."git/config".value = {
        diff.external = getExe difft;
        diff.tool = "difftastic";
        difftool.difftastic.cmd = /* sh */ ''${getExe difft} "$LOCAL" "$REMOTE"'';
      };

      # JUJUTSU INTEGRATION
      xdg.config.files."jj/config.toml".value.ui.diff-formatter = [
        (getExe difft)
        "--color"
        "always"
        "--width=$width"
        "$left"
        "$right"
      ];
    };

  # WATCHMAN
  flake.homeModules.watchman =
    { config, pkgs, ... }:
    {
      environment.sessionVariables.WATCHMAN_CONFIG_FILE = "${config.xdg.config.directory}/watchman/watchman.json";

      packages = singleton pkgs.watchman;

      xdg.config.files."watchman/watchman.json" = {
        generator = toJSON { };
        value = {
          ignore_dirs = [
            ".direnv"
            "node_modules"
            "target"
          ];
        };
      };

      xdg.config.files."jj/config.toml".generator =
        mkDefault <| (pkgs.formats.toml { }).generate "config.toml";
      xdg.config.files."jj/config.toml".value = {
        fsmonitor.backend = "watchman";
        fsmonitor.watchman.register-snapshot-trigger = true;
      };
    };
}
