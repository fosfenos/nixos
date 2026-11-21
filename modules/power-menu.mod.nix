{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe getExe';
in
{
  flake.nixosModules.desktop =
    { pkgs, ... }:
    let
      systemctl = getExe' pkgs.systemd "systemctl";

      powermenu = pkgs.writers.writeNuBin "powermenu" /* nu */ ''
        let options = [ "Suspender" "Reiniciar" "Desligar" ]

        let choice = (
          $options
          | str join "\n"
          | ${getExe pkgs.fuzzel} --dmenu
          | str trim
        )

        match $choice {
          "Suspender" => { ${systemctl} suspend }
          "Reiniciar" => { ${systemctl} reboot }
          "Desligar" => { ${systemctl} poweroff }
          _ => {}
        }
      '';
    in
    {
      home.packages = singleton powermenu;

      programs.niri.settings.binds."super+escape".action.spawn = getExe powermenu;
    };
}
