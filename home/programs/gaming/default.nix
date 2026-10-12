{ ... }:
{
  imports = [
    ./games.nix
    ./emulators.nix
    ./compat.nix

    # EMULATORS WITH SETTINGS
    ./mame.nix
  ];
}
