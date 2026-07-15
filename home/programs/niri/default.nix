{ inputs, ... }:
{
  imports = [
    inputs.niri.homeModules.niri

    ./settings.nix
    ./keybinds.nix
    ./hardware-keybinds.nix
    ./rules.nix
  ];
}
