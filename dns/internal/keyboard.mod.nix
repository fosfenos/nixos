{ node, ... }:
{
  PARENT.base.NIXOS = node.NIXOS;
  NIXOS = {
    console.keyMap = "br-abnt2";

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

  PARENT.desktop.NIXOS = node.xkb.NIXOS;
  xkb.NIXOS.programs.niri.settings.input.keyboard.xkb = {
    layout = "us";
    variant = "intl";
  };
}
