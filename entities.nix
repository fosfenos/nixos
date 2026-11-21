# Plain data, not a module: also read by the agenix CLI through `secrets.nix`.
{
  people.andi = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIH1zcMIA9vrlmdD/JBk4CQQvOIwQpBBq55JOwjmrTeJ9 andi@antigona";

  hosts.antigona = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOICgcRXXhiSxVutiModxavKMcAc9AiQZEP1tf04NxiY antigona";
  hosts.sibila = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIF8fvBbm/N5kxztdnH7dRJCuax2PjkJJproAlbXO0yzi sibila-host";
}
