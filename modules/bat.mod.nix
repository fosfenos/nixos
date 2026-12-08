{ config, lib, ... }:
let
  inherit (lib.cli) toCommandLine;
  inherit (lib.fixedPoints) fix;
  inherit (lib.generators) toLesskey;
  inherit (lib.meta) getExe;
  inherit (lib.strings) concatLines;
in
{
  flake.nixosModules.base = config.flake.nixosModules.bat;
  flake.nixosModules.bat =
    { pkgs, ... }:
    {
      environment.sessionVariables = fix (variables: {
        MANROFFOPT = "-c"; # Prevent groff from emitting ANSI color; bat does the highlighting.
        MANPAGER =
          getExe
          <| pkgs.writers.writeNuBin "man-pager" /* nu */ ''
            ^${getExe pkgs.unixtools.col} -bx
            | ^${getExe pkgs.bat} --language man --plain --color always
            | ^$env.PAGER
          '';

        JJ_PAGER = variables.PAGER;
        PAGER = getExe pkgs.less;

        # Trust our configured $PAGER under systemctl without enabling LESSSECURE.
        SYSTEMD_PAGERSECURE = "0";
      });
    };

  flake.homeModules.cli = config.flake.homeModules.bat;
  flake.homeModules.bat =
    { pkgs, ... }:
    let
      catWrapper =
        getExe
        <| pkgs.writers.writeNuBin "cat" /* nu */ ''
          def --wrapped main [...arguments: string] {
            let split = $arguments | group-by {|arg| if ($arg | path exists) { "files" } else { "options" } }

            match ($split.files? | default [] | length) {
              1 if (is-terminal --stdout) => {
                $env.LESSOPEN = $"||${getExe pkgs.bat} ($split.options? | default [] | str join ' ') --color always -- %s"
                exec $env.PAGER ...$split.files
              }

              _ => {
                exec ${getExe pkgs.bat} ...$arguments
              }
            }
          }
        '';
    in
    {
      packages = [
        pkgs.bat
        pkgs.less
      ];

      # `#env` assignments shadow the real environment, so systemd setting LESS cannot override them.
      xdg.config.files."lesskey" = {
        generator = toLesskey;
        value.env.LESS = [
          "--quit-if-one-screen"
          "--quit-on-intr"

          "--ignore-case"
          "--incsearch"
          "--LONG-PROMPT"
          "--no-edit-warn"

          "--chop-long-lines"
          "--HILITE-UNREAD"
          "--tilde"

          "--RAW-CONTROL-CHARS"
        ];
      };

      xdg.config.files."bat/config" = {
        generator =
          attrs:
          attrs
          |> toCommandLine (name: {
            option = "--${name}";
            sep = "=";
            explicitBool = false;
          })
          |> concatLines;
        value.theme = "gruvbox-dark";
      };

      xdg.config.files."nushell/settings.nu".value.abbreviations.less = "^$env.PAGER";
      xdg.config.files."nushell/config.nu".text = /* nu */ ''
        alias cat = ${catWrapper}
      '';
    };
}
