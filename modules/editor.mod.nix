{ config, lib, ... }:
let
  inherit (lib.attrsets) genAttrs;
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe;
  inherit (lib.trivial) const flip;
in
{
  flake.nixosModules.base = config.flake.nixosModules.editor;
  flake.nixosModules.editor =
    { pkgs, ... }:
    {
      environment.sessionVariables = {
        EDITOR = getExe pkgs.helix;
        VISUAL = getExe pkgs.helix;
      };
    };

  flake.homeModules.cli = config.flake.homeModules.editor;
  flake.homeModules.editor =
    { pkgs, ... }:
    let
      toml = pkgs.formats.toml { };
    in
    {
      packages = singleton pkgs.helix;

      xdg.config.files."helix/config.toml" = {
        generator = toml.generate "helix-config.toml";
        value = {
          theme = "gruvbox_dark_hard";

          editor = {
            auto-completion = false;
            bufferline = "multiple";
            color-modes = true;
            cursorline = true;
            file-picker.hidden = false;
            idle-timeout = 0;
            shell = [
              (getExe pkgs.nushell)
              "--commands"
            ];
            text-width = 100;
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

          keys =
            genAttrs [
              "normal"
              "select"
            ]
            <| const {
              D = "extend_to_line_end";
            };
        };
      };

      xdg.config.files."helix/languages.toml" = {
        generator = toml.generate "helix-languages.toml";
        value = {
          language-server = {
            nil.command = "nil";
            haskell-language-server.command = "haskell-language-server-wrapper";
            rust-analyzer.command = "rust-analyzer";
          };

          language = [
            {
              name = "nix";
              auto-format = true;
              formatter.command = "nixfmt";
            }
            {
              name = "haskell";
              auto-format = true;
              formatter.command = "fourmolu";
            }
            {
              name = "rust";
              auto-format = true;
              formatter.command = "rustfmt";
            }
          ];
        };
      };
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
          cat ${pkgs.helix}/share/applications/Helix.desktop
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
