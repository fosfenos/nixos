# nixos

NixOS configuration of two hosts, built with flake-parts and the
[Dendritic Pattern](https://github.com/mightyiam/dendritic). See
`MIGRATION.md` for the design and `AGENTS.md` for the style rules.

`dendritic` is the main line. `main` is the legacy configuration (Home Manager,
`mkHost`, flags), kept frozen as a deployable fallback and never merged.

## Layout

```
flake.nix          inputs and nixConfig only
flake.output.nix   mkFlake: extends lib with lib/, imports every **/*.mod.nix
entities.nix       public keys of people and hosts
agenix-rules.nix   agenix recipients
lib/               lib extensions (types.dns.*)
options/           top-level options: flake.nixosModules, flake.dns, unfree
modules/           one file per feature, writing into the aggregates below
hosts/<host>/      the host's node in the DNS tree and its own SYSTEM parts
```

Every Nix file that is not listed under "Exceptions" is a flake-parts module
named `*.mod.nix` and is imported automatically. New files must be tracked
(`jj file track`) before the flake can see them.

## Aggregates

Features write NixOS modules into a small set of names; importing a name is
the toggle (there are no `enable` flags of our own):

| Module | Contents | Used by |
| --- | --- | --- |
| `base` | everything every machine needs | both |
| `desktop` | graphical session, applications, `$HOME` (hjem) | antigona |
| `server` | SSH server, remote initrd unlock | sibila |
| `secureboot` | Lanzaboote | both |
| `regdom` | wireless regulatory domain | both, and the rescue ISO |

`$HOME` is managed by hjem. A feature writes hjem modules into
`flake.homeModules`, next to its system configuration:

| Home module | Contents | Users |
| --- | --- | --- |
| `cli` | shell, editor, terminal tools | andi and root |
| `desktop` | everything else | andi |

Inside a home module, options have no prefix (`packages`, `xdg.config.files`,
`config.directory`) and the system is `osConfig`. System modules read the
desktop user's `$HOME` through the `home` alias (`hjem.users.andi`).

The look of the desktop (palette, corner radius, fonts, cursor, icons) is the
`theme` option (`modules/theme.mod.nix`).

## Hosts

Hosts are nodes of `flake.dns`, root label first: `sibila.home.arpa` is
`flake.dns.arpa.home.sibila`. The core (`options/dns.mod.nix`) only has records
(`A`, `AAAA`, `CNAME`, `TXT`), the `SYSTEM` module and what derives from them
(`FQDN`, `HOSTNAME`, `NIXOS`, `SYSTEMS`). Every other field is declared by the
concern that uses it, through the `dns.node` module that every node imports:

| Field | Declared in | Meaning |
| --- | --- | --- |
| `SSH_HOST_KEY`, `INITRD_SSH_HOST_KEY` | `modules/ssh-client.mod.nix` | host keys for `known_hosts` |
| `SSH_PORT`, `INITRD_SSH_PORT` (derived) | `modules/ssh-client.mod.nix` | port of the SSH server, or null if the other machines cannot reach it |
| `BUILDER` | `modules/builder.mod.nix` | `nix.buildMachines` entry; the other machines offload to it |
| `DEPLOY` | `modules/deploy.mod.nix` | remote deploy script |
| `INSTALL`, `KEYS` | `modules/install.mod.nix` | installer from the rescue ISO, and the keys bundle it reads |

```nu
nh os switch                                              # antigona, locally
nix run .#dns.arpa.home.sibila.DEPLOY                     # --mode switch|boot|test|dry-activate
nix run .#dns.arpa.home.sibila.KEYS                       # on sibila: pack its keys for INSTALL
nix run .#dns.arpa.home.sibila.INSTALL -- <keys>          # as root on the target, from a live ISO: formats the disks
```

Inside a machine's NixOS modules, its own node is the `node` argument
(`{ node, ... }: … node.A`). Only `NIXOS` provides it, so `base` works only in
systems of the tree; a `nixosSystem` built by hand (a VM test, the rescue ISO)
must not import it.

A `BUILDER` node serves builds as the restricted `nix-ssh` user
(`nix.sshServe`), authorized for the `SSH_HOST_KEY` of every other machine;
each machine offloads with its own host key. Builders are trusted (their outputs
reach every machine unsigned), so only machines of this flake can be one: a
`BUILDER` on a node without `SYSTEM` fails evaluation.

`/etc/hosts`, SSH known hosts and the SSH client config of every machine are
generated from the tree (`modules/dns-hosts.mod.nix` for `/etc/hosts`, `modules/ssh-client.mod.nix` for SSH).

## Development environments

Toolchains are packages of this flake (`packages/environments.mod.nix`):
`bazel`, `clang`, `haskell`, `lua`, `python`, `racket`, `rust`, `rust-analyzer`.

```nu
nix shell .#rust
```

In a project, a one-line `.envrc` puts one on `PATH`; the out-link in
`.direnv/` is a GC root and is rebuilt only when `flake.lock` or the
environments change:

```bash
use environment rust
```

A Rust project with Bazel builds with `bazel` and edits with `rust-analyzer`
(rust-analyzer, rustfmt, lldb, without a compiler, so the only rustc is the one
`rules_rust` pins). `rust` is the Cargo toolchain plus `rust-analyzer`, for
projects without Bazel:

```bash
use environment bazel
use environment rust-analyzer
```

Bazel and the Rust compiler of `rules_rust` are exceptions to `flake.lock`:
`bazel` runs `bazelisk`, which downloads the version in the project's
`.bazelversion`, and `rules_rust` pins the compiler in `MODULE.bazel`. Every
Bazel project must commit `.bazelversion` and `MODULE.bazel.lock`; without
`.bazelversion`, bazelisk takes the latest release. After `nix flake update`,
run `bazel shutdown`: the server keeps the namespace it started in.

Only document-format language servers (nil, nixfmt, texlab, markdown-oxide,
yaml-language-server, vscode-langservers-extracted, taplo) are installed
globally.

## Exceptions

Files that are not auto-imported modules:

| File | Why |
| --- | --- |
| `flake.nix`, `flake.output.nix` | entry points; the indirection lets Nix ask for `pipe-operators` before parsing files that use it |
| `entities.nix` | plain data, also read by the agenix CLI through `agenix-rules.nix` |
| `agenix-rules.nix` | agenix recipients file, read by the agenix CLI |
| `lib/*.nix` | `lib` extensions (`final: prev: { ... }`), merged by `flake.output.nix` |
| `modules/emacs/init.el`, `modules/nushell/config.nu`, `hosts/sibila/scripts/*.nu` | source code read by the module next to them |
| `modules/emacs/custom.el` | Emacs `custom-file` kept in the repository; not read by Nix |
| `hosts/*/report.json` | nixos-facter hardware reports |
| `**/*.age` | agenix secrets |

Deliberate deviations from the style rules:

- `modules/niri.mod.nix` uses `mkForce` on `xdg.portal.config.niri`: nixpkgs's
  `programs.niri` defines its own portal choice, which this replaces on
  purpose (KDE as default, GNOME for screencasting).
