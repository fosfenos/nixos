{
  config,
  inputs,
  lib,
  node,
  ...
}:
let
  inherit (lib.lists) singleton;
  inherit (lib.modules) mkAliasOptionModule;
in
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS = {
    imports = singleton inputs.hjem.nixosModules.default;

    # Overwrite unmanaged colliding dotfiles on activation.
    hjem.clobberByDefault = true;

    # `base.HOME`: shell and terminal tools, for every user on every machine.
    hjem.users.andi.imports = singleton config.flake.dns.internal.base.HOME;
    hjem.users.root.imports = singleton config.flake.dns.internal.base.HOME;
  };

  PARENT.desktop.NIXOS = node.desktop.NIXOS;
  desktop.NIXOS = {
    # System modules read the desktop user's $HOME through `home`.
    imports = singleton <| mkAliasOptionModule [ "home" ] [ "hjem" "users" "andi" ];

    # `desktop.HOME`: graphical applications and desktop tools.
    hjem.users.andi.imports = singleton config.flake.dns.internal.desktop.HOME;
  };
}
