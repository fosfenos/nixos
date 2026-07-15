{ ... }:
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings = {
      "*" = {
        ServerAliveInterval = 60;
      };

      "codeberg.org" = {
        User = "git";
        IdentityFile = "~/.ssh/quimera";
        IdentitiesOnly = true;
      };
    };
  };
}
