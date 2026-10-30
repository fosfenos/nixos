{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.lists) singleton unique;
  inherit (lib.meta) getExe;
  inherit (lib.strings)
    concatLines
    concatMapStringsSep
    escape
    makeBinPath
    removeSuffix
    trim
    ;

  package = inputs.autolith.packages.${pkgs.stdenv.hostPlatform.system}.default;

  # Read-only nix frontend for the agent: allowlisted subcommands, forced
  # --read-only / --no-write-lock-file, denied escape arguments, no IFD.
  nixs = pkgs.callPackage (
    { nix, writers }:
    writers.writeNuBin "nixs" /* nu */ ''
      def is-denied [ ]: string -> bool {
        let argument = $in

        let exact = [
          "--arg-from-file"
          "--arg-from-stdin"
          "--commit-lock-file"
          "--debugger"
          "--eval-store"
          "--include"
          "--inputs-from"
          "--option"
          "--output-lock-file"
          "--override-flake"
          "--override-input"
          "--recreate-lock-file"
          "--reference-lock-file"
          "--repair"
          "--store"
          "--to"
          "--update-input"
          "--write-to"
          "-I"
        ]

        let prefixes = $exact | each {|argument|
          if ($argument | str starts-with "--") {
            $"($argument)="
          } else {
            $argument
          }
        }

        ($argument in $exact) or ($prefixes | any {|prefix| $argument | str starts-with $prefix })
      }

      def --wrapped main [...arguments: string] {
        let command = match $arguments {
          ["--version"] => ["--version"]
          ["help", ..$rest] => ["help", ...$rest]
          ["config", "show", ..$rest] => ["config", "show", ...$rest]
          ["eval", ..$rest] => ["eval", "--read-only", ...$rest]
          ["registry", "list"] => ["registry", "list"]
          ["flake", "archive", ..$rest] => ["flake", "archive", "--no-write-lock-file", ...$rest]
          ["flake", "metadata", ..$rest] => ["flake", "metadata", "--no-write-lock-file", ...$rest]
          ["flake", "show", ..$rest] => ["flake", "show", "--no-write-lock-file", ...$rest]
          ["store", "info"] => ["store", "info"]
          ["path-info", ..$rest] => ["path-info", ...$rest]
          _ => {
            print --stderr $"unsupported command: ($arguments | str join ' ')"
            exit 64
          }
        }

        let denied = $command | where { is-denied }
        if ($denied | is-not-empty) {
          print --stderr $"denied arguments: ($denied | str join ', ')"
          exit 2
        }

        exec ${getExe nix} --option allow-import-from-derivation false ...$command
      }
    ''
  ) { };

  lispString = string: ''"${escape [ "\\" "\"" ] string}"'';
  lispList = strings: "(${concatMapStringsSep " " lispString strings})";

  forbidden.rules = [
    {
      id = "git";
      commands = singleton "git*";
      justification = "Use `jj` for version control.";
    }
    {
      id = "cargo-check";
      commands = singleton "cargo check*";
      justification = "Use `cargo clippy` instead of `cargo check`.";
    }
    {
      id = "cargo-test";
      commands = singleton "cargo test*";
      justification = "Use `cargo nextest` instead of `cargo test`.";
    }
    {
      id = "find-nix-store";
      commands = [
        "find /nix/store"
        "find /nix/store *"
        "find /nix/store/"
        "find /nix/store/ *"
      ];
      justification = "Don't run `find` over the entire `/nix/store`. Search specific store paths obtained from the flake instead.";
    }
  ];

  instructions =
    [
      "Use `jj file track` instead of `git add`."
      "Use `nixs eval`."
      "Use `nixs flake archive`."
      "Use `nixs flake metadata`."
      "Use `nixs flake show`."
      "Use `nixs path-info`."
      "Run `nixs flake archive --json` once, then reference its store paths literally in separate commands."
      "Prefer nix3 commands over nix2 commands."
      "Use `nh os test` and `nh os switch` instead of `nixos-rebuild`."
      "The interactive shell is nushell; give nushell-idiomatic commands."
      "Never pass `isolation` to `task.run`; this workspace is managed by jj."
    ]
    ++ map ({ justification, ... }: justification) forbidden.rules
    |> map (instruction: "- ${instruction}")
    |> concatLines;

  initLisp = /* lisp */ ''
    ;; INSTRUCTIONS
    (define-context-contributor ncc-instructions (request)
      "Standing instructions mirrored from the Nix configuration."
      (make-context-contribution
       :identifier  "ncc-instructions"
       :instruction ${lispString instructions}
       :lifetime    ':turn
       :priority    80))

    ;; FORBIDDEN
    ${concatMapStringsSep "\n" (
      {
        id,
        commands,
        justification,
      }:
      /* lisp */ ''
        (register-context-rule
         '(:id ${lispString "forbidden-${id}"}
           :when (:output-contains ${
             commands
             |> map (command: command |> removeSuffix "*" |> trim)
             |> unique
             |> lispList
           })
           :instruction ${lispString justification}
           :priority 90
           :lifetime :while-relevant))
      ''
    ) forbidden.rules}

    ;; SETTINGS
    ;; (setf (config :model) "anthropic/MODEL-ID")
    (setf (config :reasoning-effort) :high)
    (setf (config :reasoning-traces-p) t)
    (setf (config :idle-compaction-p) nil)
  '';

  siteConfig = pkgs.symlinkJoin {
    name = "autolith-site-config";
    paths = [
      (pkgs.writeTextDir "init.lisp" initLisp)

      (pkgs.writeTextDir "agents/reviewer.sexp" /* lisp */ ''
        (:name             "reviewer"
         :description      "Review a change for regressions."
         :instructions     "Report concrete, evidence-backed findings. Do not edit files."
         :tools            ("resource.read" "search.*" "lsp.*")
         :spawns           nil
         :models           ("@parent")
         :reasoning-effort :high
         :blocking-p       t)
      '')

      (pkgs.writeTextDir "agents/simplifier.sexp" /* lisp */ ''
        (:name             "simplifier"
         :description      "Simplify recently changed code without changing behavior."
         :instructions     "Reduce accidental complexity in the changed code only. Preserve behavior and the existing architecture."
         :tools            ("resource.read" "resource.edit" "search.*" "lsp.*")
         :spawns           nil
         :models           ("@parent")
         :reasoning-effort :medium)
      '')
    ];
  };
in
{
  home.packages =
    singleton
    <| pkgs.symlinkJoin {
      inherit (package) name;

      paths = singleton package;
      nativeBuildInputs = singleton pkgs.makeWrapper;

      postBuild = /* bash */ ''
        wrapProgram $out/bin/autolith \
          --suffix PATH : ${
            makeBinPath [
              pkgs.gnused
              pkgs.gawk
              pkgs.jq
              pkgs.gnutar
              pkgs.gzip
              pkgs.ugrep
              pkgs.bfs
              pkgs.ripgrep
              nixs
            ]
          } \
          --set AUTOLITH_SITE_CONFIG_ROOT ${siteConfig} \
          --set-default AUTOLITH_TASK_MAX_CONCURRENCY 20
      '';
    };

  xdg.configFile."autolith/lsp.sexp".text = /* lisp */ ''
    (:version 1
     :servers ((:name "nil"
                :command "${getExe pkgs.nil}"
                :extensions (".nix")
                :language-id "nix"
                :root-markers ("flake.nix" ".jj"))
               (:name "rust-analyzer"
                :command "rust-analyzer"
                :extensions (".rs")
                :language-id "rust"
                :root-markers ("Cargo.toml" "MODULE.bazel" ".jj"))
               (:name "clangd"
                :command "clangd"
                :arguments ("--background-index")
                :extensions (".c" ".h")
                :language-id "c"
                :root-markers ("compile_commands.json" ".jj"))))
  '';
}
