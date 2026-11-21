{
  flake.nixosModules.base = {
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
}
