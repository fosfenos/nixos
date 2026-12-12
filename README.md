# nixos

NixOS configuration of two hosts, built with flake-parts and the
[Dendritic Pattern](https://github.com/mightyiam/dendritic). See
`MIGRATION.md` for the design and `AGENTS.md` for the style rules.

`dendritic` is the main line. `main` is the legacy configuration (Home Manager,
`mkHost`, flags), kept frozen as a deployable fallback and never merged.

## Layout

```
flake.nix          inputs and nixConfig only
flake.output.nix   mkFlake: merges sub-flake inputs, extends lib with lib/, imports every **/*.mod.nix
entities.nix       public keys of people and hosts
agenix-rules.nix   agenix recipients
lib/               lib extensions (types.dns.*, generators.*, network.*, options.*)
options/           top-level options: flake.{nixos,home,service}Modules, flake.dns, unfree
modules/           one file per concern, defining named modules attached to groups
hosts/<host>/      the host's node in the DNS tree and its own SYSTEM parts
packages/          development environments and generic rescue ISO / flasher
services/          modular service primitives (`flake.serviceModules.base`)
```

Every Nix file that is not listed under "Exceptions" is a flake-parts module
named `*.mod.nix` and is imported automatically. New files must be tracked
(`jj file track`) before the flake can see them.

One file holds one concern, with every class it configures (system, `$HOME`)
and all of its tools, so the place to change something is the concern's name:
`ssh.mod.nix` is the client, the server and their keys; `version-control.mod.nix`
is git, jujutsu and difftastic, which share the diff tool; `slop.mod.nix` is
every AI tool (Antigravity, Claude Code, autolith). Files are split by concern,
not to make them shorter.

`modules/` stays flat. A folder exists only when one of these holds:

- the concern has files that are not Nix (`nushell/config.nu`, `emacs/init.el`,
  `users/*.age`, `network/password.env.age`);
- the files exist only to extend the same feature (`nushell/`: login shell,
  completions, zoxide and colors of the nushell session);
- the files are a usage profile, applications you would drop as a whole
  (`gaming/`). Its `<folder>.mod.nix` is the generic part: applications that
  are only packages. An application that needs configuration of its own gets
  its own file next to it (`gaming/steam.mod.nix`, `mame`, `uzdoom`), imported
  by the generic part.

## Modules and groups

As in ncc, a feature defines named modules, `flake.nixosModules.<name>` and
`flake.homeModules.<name>`, and attaches each one to a group in the line above
it:

```nix
flake.nixosModules.desktop = config.flake.nixosModules.audio;
flake.nixosModules.audio = { ... };
```

Groups only list named modules; nothing is written into a group directly.
Importing a module is the toggle (there are no `enable` flags of our own), and
a module reached through two groups is merged once (`key`, see
`options/flake-outputs.mod.nix`).

Names say what the module does, not where it goes. A file's main part takes the
file's name; its other parts are named after what they configure
(`console-font` and `fonts`, `ssh`, `mosh` and `ssh-server`, `ghostty` and
`ghostty-terminfo` in `terminal.mod.nix`). A file with several tools names each
one and attaches a module named after the file that imports them (`slop`:
`claude-code`, `autolith`). A name is defined by one file only; a second file
defining it fails evaluation (`options/flake-outputs.mod.nix`). The check reads
plain definitions (`flake.nixosModules.<name> = …`); one wrapped in `mkIf` or
`mkMerge` escapes it, so named modules are never written that way.

Every machine of the DNS tree gets `base` from `SYSTEM` (`options/dns.mod.nix`),
so any module may rely on it. Hosts opt in to the rest: they import groups. A
named module can also be imported without its group when it relies on nothing
else than `base` (`bat`, `regdom`); others read options of their group
(`uzdoom` needs `hjem`, home modules read `osConfig.theme`).

| Group | Contents | Used by |
| --- | --- | --- |
| `base` | everything every machine needs, including CLI `$HOME` (`hjem` + `cli`); imported by `SYSTEM` | both |
| `desktop` | graphical session, applications, desktop `$HOME` (`hjem-desktop`) | antigona |
| `server` | SSH server, remote initrd unlock, chrony | sibila |

Two named modules are imported directly: `secureboot` (Lanzaboote) by both
hosts, and `regdom` (wireless regulatory domain, which desktops get through
`wifi`) by the rescue ISO (`packages/rescue.mod.nix`).

`$HOME` is managed by hjem. A feature writes hjem modules into
`flake.homeModules`, next to its system configuration:

| Home group | Contents | Users |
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
`flake.dns.arpa.home.sibila`. Uppercase attributes are fields, lowercase ones
are children. The core (`options/dns.mod.nix`) only has records (`A`, `AAAA`,
`CNAME`, `TXT`), `SYSTEM` and what derives from them (`FQDN`, `HOSTNAME`,
`RECORDS`, `_CHILDREN`). `SYSTEM` is written as a NixOS module (definitions
from several files merge) and read back as the evaluated system. Every other
field is declared by the concern that uses it, with its own
`options.flake.dns = mkSubmoduleOption { } …`; the submodules merge, and children
have the same merged type:

| Field | Declared in | Meaning |
| --- | --- | --- |
| `SSH_HOST_KEY`, `INITRD_SSH_HOST_KEY` | `modules/ssh.mod.nix` | host keys for `known_hosts` |
| `SSH_PORT`, `INITRD_SSH_PORT` (derived) | `modules/ssh.mod.nix` | port of the SSH server, or null if the other machines cannot reach it |
| `BUILDER` | `modules/nix.mod.nix` | `nix.buildMachines` entry; every other machine offloads to it |
| `PACKAGE`, `SHELL`, `CHECK` | `options/dns-package.mod.nix` | functions of the `perSystem` arguments; projected to `packages.dns`, `devShells.dns` and `checks.dns` |
| `BAZEL` | `options/dns-bazel.mod.nix` | per-node Bazel 9 devShell and `buildifier` formatting check |
| `RUST` | `options/dns-rust.mod.nix` | per-node Rust crate package, devShell, clippy, nextest and formatting checks |

Actions on a machine are children of its node with a `PACKAGE`, defined by the
concern for every node with a `SYSTEM`, and its `CHECK` is its toplevel, so
`nix flake check` builds every machine:

| Node | Declared in | Script |
| --- | --- | --- |
| `<host>.deploy` | `modules/deploy.mod.nix` | copies the system (unless local), shows the diff, activates (`--mode switch\|boot\|test\|dry-activate`, `--ask`) |
| `<host>.rollback` | `modules/deploy.mod.nix` | activates an earlier generation, picked interactively unless given |
| `<host>.install` | `modules/install.mod.nix` | formats the disks and installs, as root from the rescue ISO |
| `<host>.keys` | `modules/install.mod.nix` | packs the keys bundle `install` reads |

```nu
nix run .#dns.arpa.home.antigona.deploy                   # locally: no copy, no SSH
nix run .#dns.arpa.home.sibila.deploy -- --mode test      # remotely, as root over SSH
nix run .#dns.arpa.home.antigona.rollback                 # pick the generation
nix run .#dns.arpa.home.sibila.rollback -- 42 --mode boot
nix run .#dns.arpa.home.sibila.keys                       # on sibila: pack its keys for install
nix run .#dns.arpa.home.sibila.install -- <keys>          # as root on the target, from a live ISO: formats the disks
nix run .#flash-rescue -- <device>                        # writes the rescue ISO to a USB stick, preserving its `keys` partition
nix flake check                                           # builds every machine, rescue toplevel, and formatting check
```

`nh os switch` keeps working: `nixosConfigurations` holds every `SYSTEM`.

The tree is walked through `_CHILDREN` with `lib.dns.foldTree` and
`concatMapTree` (`self.dns |> concatMapTree (node: optional … node)`), never by a
generic recursion, which would descend into `SYSTEM`. `dnsFor.<system>` is the
tree with the per-system fields applied; the outputs above are folds of it.

Inside a machine's NixOS modules, its own node is the `node` argument
(`{ node, ... }: … node.A`). Only `SYSTEM` provides it, and it imports `base`
for every machine of the tree; `base` works only there, so a `nixosSystem`
built by hand (a VM test, the rescue ISO) must not import it.

`/etc/hosts`, SSH known hosts and the SSH client config of every machine are
generated from the tree (`modules/dns.mod.nix` for `/etc/hosts`, `modules/ssh.mod.nix` for SSH).

## Development environments

The essentials of each language are packages of this flake
(`packages/environments.mod.nix`): `bazel`, `clang`, `haskell`, `lua`, `python`,
`racket`, `rust`. They are the single source of every project's toolchain,
pinned by this flake's `flake.lock`. Libraries and crates are not part of them:
the project manages those in its own manifest and lock (`Cargo.lock`, `.cabal`,
`pyproject.toml`).

A project's `.envrc` loads an environment only inside the project; the
out-link in `.direnv/` is a GC root and is rebuilt only when `flake.lock` or the
environments change. Emacs picks it up through `envrc`, and Helix started from
the project's directory inherits it:

```bash
use environment rust
```

Outside a project, the shortcuts of `modules/nix.mod.nix` (from ncc) open a
`nix shell` or `nix run` of a package of this flake, as built into the running
system, or of nixpkgs:

```nu
> rust python     # nix shell of the rust and python environments
* cowsay hi       # nix run of nixpkgs's cowsay
```

Only document-format language servers (nil, nixfmt, texlab, markdown-oxide,
yaml-language-server, vscode-langservers-extracted, taplo) are installed
globally.

## Exceptions

Files that are not auto-imported modules:

| File | Why |
| --- | --- |
| `flake.nix`, `flake.output.nix` | entry points; the indirection lets Nix ask for `pipe-operators` before parsing files that use it |
| `modules/editor/flake.{nix,lock}` | sub-flake for the `helix` input, auto-merged by `flake.output.nix`; update separately with `nix flake update --flake ./modules/editor` |
| `entities.nix` | plain data, also read by the agenix CLI through `agenix-rules.nix` |
| `agenix-rules.nix` | agenix recipients file, read by the agenix CLI |
| `lib/*.nix` | `lib` extensions (`final: prev: { ... }`), merged by `flake.output.nix` |
| `modules/emacs/init.el`, `modules/nushell/config.nu`, `hosts/sibila/scripts/*.nu` | source code read by the module next to them |
| `hosts/*/report.json` | nixos-facter hardware reports |
| `**/*.age` | agenix secrets |

Deliberate deviations from the style rules:

- `modules/network/network.mod.nix` uses `mkForce` on `networking.networkmanager.dns`:
  overrides `resolved.nix`'s `"systemd-resolved"` so DHCP DNS never reaches
  `systemd-resolved` and every query uses the global DoT servers.
- `modules/ssh.mod.nix` uses `mkForce` on `boot.initrd.systemd.services.sshd.preStart`
  and `boot.initrd.secrets`: the initrd host key is read directly from the ESP at
  boot instead of being copied into the initrd image.
- `hosts/sibila/qbittorrent.mod.nix` uses `mkForce` on
  `systemd.services.qbittorrent.serviceConfig.{ProtectSystem,PrivateTmp}`:
  overrides nixpkgs's `"full"` and `false` (declared without `mkDefault`) to
  keep the internet-facing daemon under `ProtectSystem = "strict"` and
  `PrivateTmp = true`.
