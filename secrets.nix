let
  antigona = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOICgcRXXhiSxVutiModxavKMcAc9AiQZEP1tf04NxiY antigona";
  sibila = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIF8fvBbm/N5kxztdnH7dRJCuax2PjkJJproAlbXO0yzi sibila-host";
  andi = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIH1zcMIA9vrlmdD/JBk4CQQvOIwQpBBq55JOwjmrTeJ9 andi@antigona";
in
{
  # sibila
  "hosts/sibila/password.age".publicKeys = [ sibila ];
  "hosts/sibila/wg0.conf.age".publicKeys = [ sibila ];

  # antigona
  "hosts/antigona/password.age".publicKeys = [ antigona ];

  # my user
  "home/passwords/andi-password.age".publicKeys = [
    andi
    antigona
    sibila
  ];

  # network
  "hosts/system/network/password.env.age".publicKeys = [
    andi
    antigona
    sibila
  ];
}
