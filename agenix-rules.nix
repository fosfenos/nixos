let
  inherit (import ./entities.nix) people hosts;
  inherit (people) andi;
  inherit (hosts) antigona sibila;
in
{
  # SIBILA
  "dns/arpa.home/sibila/password.age".publicKeys = [
    andi
    sibila
  ];
  "dns/arpa.home/sibila/wg0.conf.age".publicKeys = [
    andi
    sibila
  ];

  # QBITTORRENT
  "dns/arpa.home/sibila/qbittorrent-password.age".publicKeys = [
    andi
    sibila
  ];

  # SLSKD
  "dns/arpa.home/sibila/slskd.env.age".publicKeys = [
    andi
    sibila
  ];

  # ANTIGONA
  "dns/arpa.home/antigona/password.age".publicKeys = [
    andi
    antigona
  ];

  # MY USER
  "dns/internal/users/andi-password.age".publicKeys = [
    andi
    antigona
    sibila
  ];

  # NETWORK
  "dns/internal/network/password.env.age".publicKeys = [
    andi
    antigona
    sibila
  ];
}
