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
        IdentityFile = "~/.ssh/sibila-git";
        IdentitiesOnly = true;
      };

      "sibila" = {
        Port = "2222";
        User = "root";
        IdentityFile = "~/.ssh/andi";
        IdentitiesOnly = true;
      };
    };
  };
}
