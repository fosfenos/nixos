{ lib, ... }:
let
  inherit (lib.lists) singleton;
  inherit (lib.meta) getExe getExe';

  powermenu =
    pkgs:
    let
      systemctl = getExe' pkgs.systemd "systemctl";
    in
    pkgs.writers.writeNuBin "powermenu" /* nu */ ''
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
  flake.nixosModules.desktop =
    { pkgs, ... }:
    {
      programs.niri.settings.binds."super+escape".action.spawn = getExe <| powermenu pkgs;
    };

  flake.homeModules.desktop =
    { pkgs, ... }:
    {
      packages = singleton <| powermenu pkgs;
    };
}
