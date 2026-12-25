# NixOS

My NixOS configuration and config files for everything I use.

## Credits & Attributions

- **[RGBCube/ncc](https://github.com/RGBCube/ncc)** — Architecture, conventions, and modules copied or adapted throughout this repository (originally under the MIT License, `Copyright (c) 2023-present RGBCube`; preserved in [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md)).
- **[NotAShelf/nyx](https://github.com/NotAShelf/nyx/blob/main/modules/core/common/system/security/kernel.nix)** (and `hsslister`) — Kernel sysctl hardening settings adapted in [`dns/internal/linux-kernel.mod.nix`](dns/internal/linux-kernel.mod.nix) (`GPL-3.0-or-later`).
- **ty (`ty@tjll.net`, `Copyright © 2012-2026`)** — [Asynchronous Emacs direnv devshells](https://blog.tjll.net/asynchronous-emacs-direnv-devshells/): idea and Elisp adapted to defer `eglot` and `racket-xp-mode` until `envrc` finishes loading in [`dns/internal/emacs/init.el`](dns/internal/emacs/init.el).

## License

Unless explicitly stated otherwise, this repository is licensed under the GNU General Public License v3.0 or later (`GPL-3.0-or-later`) — see [`LICENSE`](LICENSE). Third-party copyright and license notices are preserved in [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md).
