let
  sibila = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIF8fvBbm/N5kxztdnH7dRJCuax2PjkJJproAlbXO0yzi sibila-host";
  andi = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIH1zcMIA9vrlmdD/JBk4CQQvOIwQpBBq55JOwjmrTeJ9 sibila-andi";
in
{
  "hosts/sibila/password.age".publicKeys = [ sibila ];
  "hosts/system/network/password.env.age".publicKeys = [
    sibila
    andi
  ];
  "hosts/sibila/andi-password.age".publicKeys = [
    sibila
    andi
  ];
}
