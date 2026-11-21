{
  flake.nixosModules.desktop = {
    # Also installs the nushell `pre_prompt` hook (`enableNushellIntegration`).
    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    programs.nushell.interactiveShellInit = /* nu */ ''
      use std/config *

      # Initialize the PWD hook as an empty list if it doesn't exist
      $env.config.hooks.env_change.PWD = $env.config.hooks.env_change.PWD? | default []

      $env.config.hooks.env_change.PWD ++= [{||
        if (which direnv | is-empty) {
          # if direnv isn't installed, do nothing
          return
        }

        direnv export json | from json | default {} | load-env
        # if direnv changes the PATH, it will become a string and we need to re-convert it to a list
        $env.PATH = do (env-conversions).path.from_string $env.PATH
      }]
    '';
  };
}
