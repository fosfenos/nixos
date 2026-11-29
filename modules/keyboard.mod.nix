{ config, ... }:
{
  flake.nixosModules.base = config.flake.nixosModules.keyboard;
  flake.nixosModules.keyboard = {
    # Console keymap
    console.keyMap = "br-abnt2";

    # Keyboars rules
    services.keyd = {
      enable = true;

      keyboards.default = {
        settings = {
          main = {
            capslock = "overload(control, esc)";
          };
        };
      };
    };
  };

  flake.nixosModules.desktop = config.flake.nixosModules.xkb-layout;
  flake.nixosModules.xkb-layout.programs.niri.settings.input.keyboard.xkb = {
    layout = "us";
    variant = "intl";
  };
}
