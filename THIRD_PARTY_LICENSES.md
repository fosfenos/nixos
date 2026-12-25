# Third-Party Licenses

This repository is licensed under the GNU General Public License v3.0 or later ([`LICENSE`](LICENSE)). The following third-party works are copied or adapted in parts of this repository under their respective original terms:

## RGBCube/ncc

Source: <https://github.com/RGBCube/ncc>

Architecture, conventions, and modules copied or adapted throughout this repository.

```text
MIT License

Copyright (c) 2023-present RGBCube

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## NotAShelf/nyx

Source: <https://github.com/NotAShelf/nyx/blob/main/modules/core/common/system/security/kernel.nix>

Kernel sysctl hardening settings adapted in [`dns/internal/linux-kernel.mod.nix`](dns/internal/linux-kernel.mod.nix). Licensed under the GNU General Public License v3.0 or later ([`LICENSE`](LICENSE)).

## ty (`ty@tjll.net`)

Source: <https://blog.tjll.net/asynchronous-emacs-direnv-devshells/>

`Copyright © 2012-2026 ty@tjll.net`

Idea and Emacs Lisp code adapted to defer `eglot` and `racket-xp-mode` until `envrc` finishes loading in [`dns/internal/emacs/init.el`](dns/internal/emacs/init.el), attributed per the author's blog reuse notice.
