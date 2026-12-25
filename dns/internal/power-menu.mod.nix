{ lib, node, ... }:
let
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
        | ^${getExe pkgs.fuzzel} --dmenu
        | str trim
      )

      match $choice {
        "Suspender" => { ^${systemctl} suspend }
        "Reiniciar" => { ^${systemctl} reboot }
        "Desligar" => { ^${systemctl} poweroff }
        _ => {}
      }
    '';
in
{
  PARENT.desktop.NIXOS = node.NIXOS;
  NIXOS =
    { pkgs, ... }:
    {
      programs.niri.settings.binds."super+escape".action.spawn = getExe <| powermenu pkgs;
    };
}
