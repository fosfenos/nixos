{
  people.andi = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIH1zcMIA9vrlmdD/JBk4CQQvOIwQpBBq55JOwjmrTeJ9 andi@antigona";

  hosts.antigona = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOICgcRXXhiSxVutiModxavKMcAc9AiQZEP1tf04NxiY antigona";
  hosts.sibila = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIF8fvBbm/N5kxztdnH7dRJCuax2PjkJJproAlbXO0yzi sibila-host";

  initrd.sibila = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINxgutqupLa5TkCig8dN0J8Qbuw6VfAxGTD11uatv8M7 sibila-initrd";

  sshfs.antigona = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOA5UCEhEvteDp/dKkJuY8OHqcQx51024xhCW9aPjuTU antigona-sshfs";

  # SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU, as published by GitHub.
  forges.github = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";

  # SHA256:fLyp6ivr5HqmGI8yJiPYstTiJa2AXF/RAa9kF/ur1xo, via ssh-keyscan.
  forges.tangled = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAII2UShEm/FFPmYZUizaPnIqOJuynoCQpcLhl5PPHd02n";
}
