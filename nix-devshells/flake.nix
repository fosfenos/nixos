{
  description = "Devshells templates";

  outputs = { self }: {
    templates = {
      rust = {
        path = ./templates/rust;
        description = "Rust devshell";
      };

      haskell = {
        path = ./templates/haskell;
        description = "Haskell devshell";
      };

      racket = {
        path = ./templates/racket;
        description = "Racket devshell";
      };

      clang = {
        path = ./templates/clang;
        description = "C devshell";
      };
    };
  };
}
