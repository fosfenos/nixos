{
  config,
  lib,
  ...
}:
let
  inherit (lib.attrsets)
    genAttrs
    getAttr
    mapAttrs'
    mapAttrsToList
    nameValuePair
    optionalAttrs
    unionOfDisjoint
    ;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.trivial) const flip;

  helix =
    pkgs:
    pkgs.callPackage "${config.flake.dns.com.helix-editor.helix.SOURCE}/default.nix" {
      gitRev = config.flake.dns.com.helix-editor.helix.SOURCE.rev;

      # WORKAROUND: tree-sitter-perl's bundled `src/bsearch.c` defines `void *bsearch(...)`,
      # which collides with glibc 2.43+'s C23 `_Generic` macro for `bsearch`.
      grammarOverlays = singleton (
        _: prev: {
          perl = prev.perl.overrideAttrs (old: {
            postPatch = (old.postPatch or "") + /* bash */ ''
              substituteInPlace src/bsearch.c \
                --replace-fail 'void *bsearch(' $'#undef bsearch\nvoid *bsearch('
            '';
          });
        }
      );
    };
in
{
  flake.dns.com.helix-editor.helix.SOURCE = "github:helix-editor/helix/master";

  flake.nixosModules.base = config.flake.nixosModules.editor;
  flake.nixosModules.editor =
    { pkgs, ... }:
    {
      environment.sessionVariables = {
        EDITOR = getExe <| helix pkgs;
        VISUAL = getExe <| helix pkgs;
      };
    };

  flake.homeModules.cli.imports = [
    config.flake.homeModules.editor
    config.flake.homeModules.helix-nushell
  ];

  flake.homeModules.editor =
    { pkgs, ... }:
    let
      toml = pkgs.formats.toml { };
    in
    {
      packages = singleton <| helix pkgs;

      xdg.config.files."helix/config.toml" = {
        generator = toml.generate "helix-config.toml";
        value = {
          theme = "gruvbox_dark_hard";

          editor = {
            auto-completion = false;
            bufferline = "multiple";
            color-modes = true;
            cursorline = true;
            end-of-line-diagnostics = "hint";
            file-picker.hidden = false;
            idle-timeout = 0;
            insert-final-newline = true;
            rainbow-brackets = true;
            shell = [
              (getExe pkgs.nushell)
              "--commands"
            ];
            text-width = 100;
            trim-final-newlines = true;
            trim-trailing-whitespace = true;
          };

          editor.inline-diagnostics = {
            cursor-line = "disable";
            other-lines = "disable";
          };

          editor.cursor-shape = {
            insert = "bar";
            normal = "block";
            select = "underline";
          };

          editor.statusline.mode = {
            insert = "INSERT";
            normal = "NORMAL";
            select = "SELECT";
          };

          editor.indent-guides = {
            character = "▏";
            render = true;
          };

          editor.whitespace = {
            characters.tab = "→";
            render.tab = "all";
          };

          keys.insert.A-r = "reverse_selection_contents";

          keys.normal = {
            D = "extend_to_line_end";
            A-r = "reverse_selection_contents";
            A-w = "move_next_sub_word_start";
            A-b = "move_prev_sub_word_start";
            A-e = "move_next_sub_word_end";
          };

          keys.select = {
            D = "extend_to_line_end";
            A-r = "reverse_selection_contents";
            A-w = "extend_next_sub_word_start";
            A-b = "extend_prev_sub_word_start";
            A-e = "extend_next_sub_word_end";
          };
        };
      };

      xdg.config.files."helix/languages.toml" = {
        generator =
          value:
          value
          // optionalAttrs (value ? language) {
            language = value.language |> mapAttrsToList (name: unionOfDisjoint { inherit name; });
          }
          |> toml.generate "helix-languages.toml";
        value = {
          language-server.nil.command = "nil";
          language-server.haskell-language-server.command = "haskell-language-server-wrapper";

          language-server.rust-analyzer = {
            command = "rust-analyzer";
            config = {
              cargo.features = "all";
              check.command = "clippy";
              completion.callable.snippets = "add_parentheses";
              diagnostics.disabled = [
                "inactive-code"
                "unlinked-file"
              ];
            };
          };

          language.nix = {
            auto-format = true;
            formatter.command = "nixfmt";
          };

          language.haskell = {
            auto-format = true;
            formatter.command = "fourmolu";
          };

          language.python = {
            auto-format = true;
            language-servers = [
              "ty"
              "ruff"
            ];
          };

          language.rust = {
            auto-format = true;
            formatter.command = "rustfmt";
          };

          language.starlark = {
            auto-format = true;
            formatter.command = "buildifier";
            formatter.args = singleton "--mode=format";
          };

          language.toml.auto-format = true;
        };
      };
    };

  flake.homeModules.helix-nushell =
    { config, osConfig, ... }:
    {
      xdg.config.files."nushell/settings.nu".value = {
        edit_mode = "helix";
        cursor_shape =
          config.xdg.config.files."helix/config.toml".value.editor.cursor-shape
          |> mapAttrs' (
            mode: value:
            nameValuePair "helix_${mode}"
            <| getAttr value {
              bar = "line";
              block = "block";
              underline = "underscore";
            }
          );
      }
      // optionalAttrs (osConfig ? theme) {
        color_config.selection = {
          bg = "#${osConfig.theme.colors.base02}";
          attr = "normal";
        };
        color_config.selection_cursor = {
          attr = "normal";
        };
      };

      xdg.config.files."nushell/config.nu".text = /* nu */ ''
        $env.config.buffer_editor = [ $env.EDITOR "{file}:{line}:{col}" ]
      '';
    };

  flake.homeModules.desktop.imports = [
    config.flake.homeModules.editor-lsp
    config.flake.homeModules.editor-mime
  ];

  # Only document-format language servers are global; toolchain-coupled
  # ones live in the environments (packages/environments.mod.nix).
  flake.homeModules.editor-lsp =
    { pkgs, ... }:
    {
      packages = [
        # HTML
        pkgs.vscode-langservers-extracted

        # LATEX
        pkgs.texlab

        # MARKDOWN
        pkgs.markdown-oxide

        # NIX
        pkgs.nixfmt
        pkgs.nil

        # YAML
        pkgs.yaml-language-server

        # TOML
        pkgs.taplo
      ];
    };

  flake.homeModules.editor-mime =
    { pkgs, ... }:
    {
      xdg.data.files."applications/Helix.desktop".source = pkgs.runCommand "Helix.desktop" { } /* bash */ ''
        {
          cat ${helix pkgs}/share/applications/Helix.desktop
          printf '\nNoDisplay=true\n'
        } > "$out"
      '';

      xdg.mime-apps.default-applications = flip genAttrs (const "Helix.desktop") [
        "application/x-shellscript"
        "text/english"
        "text/plain"
        "text/x-c"
        "text/x-c++"
        "text/x-c++hdr"
        "text/x-c++src"
        "text/x-chdr"
        "text/x-csrc"
        "text/x-java"
        "text/x-makefile"
        "text/x-moc"
        "text/x-pascal"
        "text/x-tcl"
        "text/x-tex"
      ];
    };
}
