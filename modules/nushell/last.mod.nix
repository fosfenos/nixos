{ config, ... }:
{
  flake.homeModules.cli = config.flake.homeModules.nushell-last;
  flake.homeModules.nushell-last.xdg.config.files."nushell/config.nu".text = /* nu */ ''
    $env.config.hooks.display_output = {||
      tee { table --expand | print }
      # SQLiteDatabase doesn't support equality comparisions
      | try { if $in != null { $env.last = $in } }
    }

    # Retrieve the output of the last command.
    def _ []: nothing -> any {
      $env.last?
    }
  '';
}
