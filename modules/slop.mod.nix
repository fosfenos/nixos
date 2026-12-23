{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib.attrsets) filterAttrs isAttrs mapAttrsToList;
  inherit (lib.lists)
    concatMap
    elem
    flatten
    optional
    singleton
    unique
    ;
  inherit (lib.meta) getExe';
  inherit (lib.strings)
    concatMapStrings
    concatMapStringsSep
    escapeShellArg
    hasPrefix
    makeBinPath
    removePrefix
    removeSuffix
    toJSON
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

  # Expand bind-mounted paths to their backing device paths so string-based path
  # deny rules cannot be bypassed through the underlying mount point.
  withBindSources =
    osConfig: paths:
    let
      binds = filterAttrs (_: fs: elem "bind" (fs.options or [ ])) (osConfig.fileSystems or { });
      aliases =
        path:
        binds
        |> mapAttrsToList (
          mount: fs:
          optional (path == mount || hasPrefix "${mount}/" path) (
            if path == mount then fs.device else "${fs.device}/${removePrefix "${mount}/" path}"
          )
        )
        |> flatten;
    in
    unique <| paths ++ concatMap aliases paths;

  # Sensitive paths denied to every agent's native file tools.
  forbiddenPaths =
    { config, osConfig, ... }:
    withBindSources osConfig [
      "${config.directory}/.ssh"
      "${config.xdg.data.directory}/gnupg"
      "${config.xdg.config.directory}/discord"
      "${config.xdg.config.directory}/gh"
      "${config.xdg.config.directory}/keepassxc"
      "${config.xdg.config.directory}/net.imput.helium"
      config.xdg.config.files."user-dirs.dirs".value.XDG_DOCUMENTS_DIR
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
  unfree = singleton "antigravity-cli";

  flake.homeModules.desktop = config.flake.homeModules.slop;
  flake.homeModules.slop = {
    imports = [
      config.flake.homeModules.antigravity
      config.flake.homeModules.autolith
    ];

    xdg.config.files."agents/skills".type = "directory";
  };

  # ANTIGRAVITY
  flake.homeModules.antigravity =
    {
      config,
      osConfig,
      pkgs,
      ...
    }:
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
          enableTerminalSandbox = true;

          permissions.allow =
            unique (map toRule allowed.commands) ++ map (path: "read_file(${path})") allowed.paths;
          permissions.deny =
            unique (concatMap ({ commands, ... }: map toRule commands) forbidden.rules)
            ++ map (path: "read_file(${path})") (forbiddenPaths {
              inherit config osConfig;
            });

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

      xdg.config.files."antigravity/config/skills.json".text = toJSON {
        entries = singleton {
          path = "${config.xdg.config.directory}/agents/skills";
        };
      };
    };

  # AUTOLITH
  # Built against our own nixpkgs instead of upstream's pinned one: a single
  # nixpkgs in the closure, and no third-party binary cache to trust.
  flake.homeModules.autolith =
    {
      config,
      osConfig,
      pkgs,
      ...
    }:
    let
      siteConfigRoot = pkgs.writeTextDir "init.lisp" /* lisp */ ''
        (in-package #:autolith)

        (setf *tool-path-blacklist*
              '(${
                forbiddenPaths { inherit config osConfig; }
                |> concatMapStringsSep "\n        " (path: toJSON "${path}/")
              }))

        (setf (config :extra-skill-roots)
              '(${toJSON "${config.xdg.config.directory}/agents/skills/"}))
      '';

      autolith = import "${inputs.autolith}/nix/package.nix" {
        inherit (inputs.autolith.inputs) defingerprinter;
        src = inputs.autolith;
        siteConfigRoot = "${siteConfigRoot}";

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
