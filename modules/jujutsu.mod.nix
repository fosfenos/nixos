{ lib, ... }:
let
  inherit (lib.meta) getExe;
in
{
  flake.nixosModules.desktop =
    { config, pkgs, ... }:
    let
      difft = pkgs.writeShellScriptBin "difft" /* bash */ ''
        exec ${getExe pkgs.difftastic} --background dark "$@"
      '';
    in
    {
      home.packages = [
        pkgs.jjui
        pkgs.jujutsu
        pkgs.mergiraf
      ];

      home.xdg.config.files."jj/config.toml".source = pkgs.writers.writeTOML "config.toml" {
        user.name = "andi";
        user.email = "ti.chiamo.ti.chiamo.chimera@gmail.com";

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

        aliases.a = [ "abandon" ];

        aliases.c = [ "commit" ];
        aliases.ci = [
          "commit"
          "--interactive"
        ];

        aliases.d = [ "diff" ];

        aliases.e = [ "edit" ];

        aliases.l = [ "log" ];
        aliases.la = [
          "log"
          "--revisions"
          "::"
        ];

        aliases.r = [ "rebase" ];

        aliases.res = [ "resolve" ];

        aliases.resa = [ "resolve-ast" ];
        aliases.resolve-ast = [
          "resolve"
          "--tool"
          "${getExe pkgs.mergiraf}"
        ];

        aliases.s = [ "squash" ];
        aliases.si = [
          "squash"
          "--interactive"
        ];

        aliases.sh = [ "show" ];

        aliases.u = [ "undo" ];

        aliases.fork = [
          "util"
          "exec"
          "--"
          (pkgs.writeScript "jj-fork" /* nu */ ''
            #!${getExe pkgs.nushell}
            #

            gh repo fork --remote
            gh repo set-default upstream

            let trunk = jj --ignore-working-copy config get 'revset-aliases."trunk()"'
            jj --ignore-working-copy config set --repo 'revset-aliases."trunk()"' ($trunk | str replace "origin" "upstream")

            jj git fetch

            jj bookmark track ($trunk | split row "@" | first) --remote upstream
            jj bookmark track ($trunk | split row "@" | first) --remote origin
          '')
        ];

        revsets.bookmark-advance-to = # python
          ''
            heads(::@ & ~description(exact:"") & (~empty() | merges()))
          '';

        revsets.log = # python
          ''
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

        ui.diff-formatter = [
          (getExe difft)
          "--color"
          "always"
          "$left"
          "$right"
        ];

        templates.draft_commit_description = # python
          ''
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

        templates.git_push_bookmark = # python
          ''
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
        signing.key = "${config.home.directory}/.ssh/sibila-git.pub";
      };
    };
}
