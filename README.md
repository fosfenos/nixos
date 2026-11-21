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
secrets.nix        agenix recipients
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
| `iso` | live image; used only by `.IMAGE` | — |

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
`flake.dns.arpa.home.sibila`. Each node has records (`A`, ...), an
`SSH_HOST_KEY` and a `SYSTEM` module; everything else is derived:

```nu
nh os switch                                              # antigona, locally
nix run .#dns.arpa.home.sibila.DEPLOY                     # --mode switch|boot|test|dry-activate
nix build .#dns.arpa.home.sibila.IMAGE                    # live ISO
nix build .#dns.arpa.home.sibila.INSTALL                  # run as root on the target, from a live ISO: formats the disks
```

`/etc/hosts`, SSH known hosts and the SSH client config of every machine are
generated from the tree (`modules/dns-hosts.mod.nix`).

## Development environments

Toolchains are packages of this flake (`packages/environments.mod.nix`):
`clang`, `haskell`, `lua`, `python`, `racket`, `rust`.

```nu
nix shell .#rust
```

In a project, a one-line `.envrc` puts one on `PATH`; the out-link in
`.direnv/` is a GC root and is rebuilt only when `flake.lock` or the
environments change:

```bash
use environment rust
```

Only document-format language servers (nil, nixfmt, texlab, markdown-oxide,
yaml-language-server, vscode-langservers-extracted, taplo) are installed
globally.

## Exceptions

Files that are not auto-imported modules:

| File | Why |
| --- | --- |
| `flake.nix`, `flake.output.nix` | entry points; the indirection lets Nix ask for `pipe-operators` before parsing files that use it |
| `entities.nix` | plain data, also read by the agenix CLI through `secrets.nix` |
| `secrets.nix` | agenix recipients file, read by the agenix CLI |
| `lib/*.nix` | `lib` extensions (`final: prev: { ... }`), merged by `flake.output.nix` |
| `modules/emacs/init.el`, `modules/nushell/config.nu`, `hosts/sibila/scripts/*.nu` | source code read by the module next to them |
| `modules/emacs/custom.el` | Emacs `custom-file` kept in the repository; not read by Nix |
| `hosts/*/report.json` | nixos-facter hardware reports |
| `**/*.age` | agenix secrets |

Deliberate deviations from the style rules:

- `modules/niri.mod.nix` uses `mkForce` on `xdg.portal.config.niri`: nixpkgs's
  `programs.niri` defines its own portal choice, which this replaces on
  purpose (KDE as default, GNOME for screencasting).
