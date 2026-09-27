let
  inherit (import ./keys.nix) antigona sibila andi;
in
{
  # SIBILA
  "hosts/sibila/password.age".publicKeys = [ sibila ];
  "hosts/sibila/wg0.conf.age".publicKeys = [ sibila ];

  # ANTIGONA
  "hosts/antigona/password.age".publicKeys = [ antigona ];

  # MY USER
  "home/passwords/andi-password.age".publicKeys = [
    andi
    antigona
    sibila
  ];

  # NETWORK
  "hosts/system/network/password.env.age".publicKeys = [
    andi
    antigona
    sibila
  ];
}
