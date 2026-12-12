{ lib, self, ... }:
let
  inherit (lib.meta) getExe;
in
{
  perSystem =
    { pkgs, ... }:
    {
      formatter = pkgs.nixfmt-tree;

      checks.formatting = pkgs.runCommand "check-formatting" { } /* bash */ ''
        ${getExe pkgs.fd} --extension nix --type file --hidden --no-ignore . ${self} \
          --exec-batch ${getExe pkgs.nixfmt} --check
        touch "$out"
      '';
    };
}
