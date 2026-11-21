let
  inherit (import ./keys.nix) antigona sibila andi;
in
{
  # SIBILA
  "hosts/sibila/password.age".publicKeys = [
    andi
    sibila
  ];
  "hosts/sibila/wg0.conf.age".publicKeys = [
    andi
    sibila
  ];

  # ANTIGONA
  "hosts/antigona/password.age".publicKeys = [
    andi
    antigona
  ];

  # MY USER
  "modules/users/andi-password.age".publicKeys = [
    andi
    antigona
    sibila
  ];

  # NETWORK
  "modules/network/password.env.age".publicKeys = [
    andi
    antigona
    sibila
  ];
}
