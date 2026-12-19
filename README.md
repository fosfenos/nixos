# NixOS

Andi's personal NixOS flake and config files!

## Credits & Attributions

- **[RGBCube/ncc](https://github.com/RGBCube/ncc)** — Architecture, conventions, and modules copied or adapted throughout this repository. Licensed under the MIT License (`Copyright (c) 2023-present RGBCube`); see [`LICENSE.md`](LICENSE.md).
- **ty (`ty@tjll.net`, `Copyright © 2012-2026`)** — [Asynchronous Emacs direnv devshells](https://blog.tjll.net/asynchronous-emacs-direnv-devshells/): idea and Elisp adapted to defer `eglot` and `racket-xp-mode` until `envrc` finishes loading in [`modules/emacs/init.el`](modules/emacs/init.el).
- **[NotAShelf/nyx](https://github.com/NotAShelf/nyx/blob/main/modules/core/common/system/security/kernel.nix)** (and `hsslister`) — Kernel sysctl hardening settings in [`modules/linux-kernel.mod.nix`](modules/linux-kernel.mod.nix).

## License

This repository is licensed under the MIT License — see [`LICENSE.md`](LICENSE.md).
