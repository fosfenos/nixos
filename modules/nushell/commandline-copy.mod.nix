{ config, ... }:
{
  flake.homeModules.cli = config.flake.homeModules.nushell-commandline-copy;
  flake.homeModules.nushell-commandline-copy.xdg.config.files."nushell/config.nu".text = /* nu */ ''
    # `nu-highlight` with default colors
    #
    # Custom themes can produce a lot more ansi color codes and make the output
    # exceed discord's character limits
    def nu-highlight-default [] {
      let input = $in
      $env.config.color_config = {}
      $input | nu-highlight
    }

    # Copy the current commandline, add syntax highlighting, wrap it in a
    # markdown code block, copy that to the system clipboard.
    #
    # Perfect for sharing code snippets on Discord.
    def "nu-keybind commandline-copy" []: nothing -> nothing {
      use std/clip

      commandline
      | nu-highlight-default
      | ansi opt --compat
      | [
        "```ansi"
        $in
        "```"
      ]
      | str join (char nl)
      | clip copy52 --ansi
    }

    $env.config.keybindings ++= [
      {
        name: copy_color_commandline
        modifier: control_alt
        keycode: char_c
        mode: [ helix_insert helix_normal helix_select ]
        event: {
          send: executehostcommand
          cmd: 'nu-keybind commandline-copy'
        }
      }
    ]
  '';
}
