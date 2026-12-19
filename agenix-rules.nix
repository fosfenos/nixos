let
  inherit (import ./entities.nix) people hosts;
  inherit (people) andi;
  inherit (hosts) antigona sibila;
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

  # QBITTORRENT
  "hosts/sibila/qbittorrent-password.age".publicKeys = [
    andi
    sibila
  ];

  # SLSKD
  "hosts/sibila/slskd.env.age".publicKeys = [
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
