{ config, lib, ... }:
let
  inherit (lib.generators) toGitINI toYAML;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
in
{
  flake.homeModules.desktop = config.flake.homeModules.version-control;
  flake.homeModules.version-control.imports = [
    config.flake.homeModules.git
    config.flake.homeModules.jujutsu
    config.flake.homeModules.difftastic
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
        version = 1;
      };

      # Other features (e.g. difftastic) add to `value`.
      xdg.config.files."git/config" = {
        generator = toGitINI;
        value = {
          user.name = "andi";
          user.email = "ti.chiamo.ti.chiamo.chimera@gmail.com";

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

      # Other features (e.g. difftastic) add to `value`.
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
          "${getExe pkgs.mergiraf}"
        ];

        aliases.s = singleton "squash";
        aliases.si = [
          "squash"
          "--interactive"
        ];

        aliases.sh = singleton "show";

        aliases.u = singleton "undo";

        aliases.fork = [
          "util"
          "exec"
          "--"
          (
            getExe
            <| pkgs.writers.writeNuBin "jj-fork" /* nu */ ''
              ^${gh} repo fork --remote
              ^${gh} repo set-default upstream

              let trunk = ^${jj} --ignore-working-copy config get 'revset-aliases."trunk()"'
              ^${jj} --ignore-working-copy config set --repo 'revset-aliases."trunk()"' ($trunk | str replace "origin" "upstream")

              ^${jj} git fetch

              ^${jj} bookmark track ($trunk | split row "@" | first) --remote upstream
              ^${jj} bookmark track ($trunk | split row "@" | first) --remote origin
            ''
          )
        ];

        revsets.bookmark-advance-to = /* jjrevset */ ''
          heads(::@ & ~description(exact:"") & (~empty() | merges()))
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
          "rad"
        ];
        git.push = "origin";
        revsets.git-sign-on-push = "~signed() & mine()";

        signing.backend = "ssh";
        signing.behavior = "drop"; # To not error on leftover signatures from the past.
        signing.key = "${config.directory}/.ssh/sibila-git.pub";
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
        "$left"
        "$right"
      ];
    };
}
