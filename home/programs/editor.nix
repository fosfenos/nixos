{ lib, pkgs, ... }:
let
  inherit (lib.attrsets) genAttrs;
  inherit (lib.trivial) const flip;
in
{
  programs.helix = {
    enable = true;

    settings = {
      theme = "gruvbox_dark_hard";

      editor = {
        auto-completion = false;
        bufferline = "multiple";
        color-modes = true;
        cursorline = true;
        file-picker.hidden = false;
        idle-timeout = 0;
        shell = [
          "nu"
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

  xdg.configFile."helix/languages.toml".text = ''
    [language-server.nil]
    command = "nil"

    [[language]]
    name = "nix"
    auto-format = true
    formatter = { command = "nixfmt" }

    [language-server.haskell-language-server]
    command = "haskell-language-server-wrapper"

    [[language]]
    name = "haskell"
    auto-format = true
    formatter = { command = "fourmolu" }

    [language-server.rust-analyzer]
    command = "rust-analyzer"

    [[language]]
    name = "rust"
    auto-format = true
    formatter = { command = "rustfmt" }
  '';

  xdg.mimeApps.defaultApplications = flip genAttrs (const "Helix.desktop") [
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

  home.packages = [
    # CMAKE
    pkgs.cmake-language-server

    # GO
    pkgs.gopls

    # HTML
    pkgs.vscode-langservers-extracted

    # KOTLIN
    pkgs.kotlin-language-server

    # LATEX
    pkgs.texlab

    # LUA
    pkgs.lua-language-server

    # MARKDOWN
    pkgs.markdown-oxide

    # NIX
    pkgs.nixfmt
    pkgs.nil

    # PYTHON
    pkgs.basedpyright

    # RUST
    pkgs.rust-analyzer
    pkgs.lldb

    # HASKELL
    pkgs.haskell-language-server
    pkgs.fourmolu

    # TYPESCRIPT & OTHERS
    pkgs.deno

    # YAML
    pkgs.yaml-language-server
  ];
}
