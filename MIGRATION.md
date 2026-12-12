# MIGRATION.md — Context for AI assistants

This file tells an AI assistant working **locally in this repository** what the
owner is trying to achieve, what has already been decided, what is still open,
and how to work. Read it fully before proposing structural changes.

Authority order when instructions conflict:

1. The owner's message in the current session.
2. The project rules (style and tooling rules, summarized in §12).
3. This file.
4. Upstream documentation and examples. **Do not assume this repository follows
   upstream examples.** Adapt to the architecture described here.

If a decision is marked **OPEN** below, do not pick it silently. Present the
options with trade-offs and ask.

---

## 1. Owner and environment

- Owner: Andi. Works alone on this repository.
- Two hosts:
  - **antigona** — primary desktop (Ryzen 5700X, Intel Arc B580, 120 GB SSD +
    1 TB HDD). The only machine where the repository is cloned and the only
    deployment source.
  - **sibila** — Dell laptop (i3-6006U, HD 520) repurposed as a 24/7 headless
    server (seedbox, storage). No repository clone; deployed remotely from
    antigona over SSH (port 2222, root by key).
- There is **no other development machine**. Ignore any older note that
  mentions an Arch Linux build machine or a USB key that provides boot keys;
  both are obsolete.
- Shell: **nushell**. Every command you suggest must be idiomatic nushell
  (`glob`, not `find`; `o+e>|`, not `2>&1`; nushell pipelines and structured
  data). Do not write bash one-liners for the owner to run.
- Version control: **jj (Jujutsu)**. Never use `git`. New files must be tracked
  with `jj file track <path>` before any flake evaluation can see them.
- Forge: Codeberg.
- System management: **nh** (`nh os build`, `nh os test`, `nh os switch`,
  `nh os boot`, `nh clean`). Avoid `nixos-rebuild` and never suggest `nix-env`.
- Privilege escalation: `run0`. There is no `sudo` on the hosts.
- Nix access for the agent: `nixs`, a read-only wrapper around `nix` with
  `allow-import-from-derivation = false`. Allowed: `nixs eval`,
  `nixs flake archive`, `nixs flake metadata`, `nixs flake show`,
  `nixs path-info`. Use nix3 commands only.
- Never `find` over `/nix/store`. Run `nixs flake archive --json` once and then
  search the literal store paths it printed.

---

## 2. Values (why the system is built this way)

These are the criteria to judge every proposal against.

- **Single source of truth.** The flake describes the whole infrastructure. No
  second reconciliation loop, no state that must be fixed by hand, no silent
  overrides. "A NixOS configuration is a growing list of things you have decided
  to never fix manually again." Any recurring manual step is a candidate for
  automation or declarative description.
- **Declarative over imperative.** If a declarative equivalent exists, the
  imperative one is wrong here. Activation scripts are a last resort; prefer
  systemd units, tmpfiles rules and generated files.
- **Immutability.** The running system should be a pure function of the flake.
  Mutable runtime state is a liability to be minimized, isolated and declared
  (see impermanence, §8). Distinguish runtime-mutable files (e.g. Chromium
  `Preferences`) from declarative configuration; never place the former under
  managed config files.
- **Functional style.** No `rec`, no hidden mutation, no `builtins.` in modules.
  Data flows through the module system; values are computed, not duplicated.
  Prefer pipelines (`|>`, `<|`) and small pure functions.
- **No IFD.** Evaluation must never build derivations to obtain data. Any design
  that needs `importJSON (some derivation)` or generated Nix code (e.g.
  crate2nix `generatedCargoNix`) is rejected for the core configuration. The
  owner may accept a deliberate, local exception when its advantage is real
  (documented in the README); `nixs`, which runs with IFD disabled, is a
  restriction of agents, not of the owner.
- **Good abstraction, not less abstraction.** Abstraction is welcome, and
  encouraged, when it is good:
  - it names a real concept of the domain (a host is a DNS node, a feature is a
    module, an environment is a package);
  - it has an explicit contract: typed options, documented semantics,
    `readOnly` derived values;
  - it removes duplication or makes invalid states unrepresentable (e.g. the
    type check that rejects uppercase DNS labels);
  - it composes through the module system instead of around it.

  Reject abstraction that only hides code, renames upstream options, wraps a
  single upstream option (the import is the toggle), splits files just to make
  them shorter, or exists for hypothetical future reuse. The test: after the
  abstraction, is the system easier to reason about as a whole?
- **Single rigid criterion over case-by-case.** When a line is drawn (e.g. "all
  toolchain LSPs come from the project's devShell"), it applies everywhere.
  Deliberate exceptions are documented in a README, never embedded silently.
- **`mkForce` is not a conflict silencer.** It can drop contributions from other
  modules. Use `mkDefault` on shared definitions and plain assignment for
  per-host values.
- **Security by construction.** Secure Boot (Lanzaboote) on both hosts,
  `security.protectKernelImage`, `security.lockKernelModules` on sibila,
  qBittorrent confined to a VPN namespace (`vpn-confinement`), no graphical
  polkit agent, no GUI apps that need privilege elevation. Pending TODO:
  re-enable `module.sig_enforce=1` and `lockdown=confidentiality` once NixOS
  embeds module-signing certificates in the kernel. Keep the attack surface
  small: a service stays only if it solves a real problem for the owner.
- **Reproducibility and redeployability.** Installing a clean machine should
  take one command and no manual steps.
- **Long-term direction.** Interest in formal design, efficiency, sandboxing per
  application/project, and operating-system ideas closer to the Xerox systems
  (environment as a coherent, introspectable whole).

---

## 3. State before the migration (legacy, kept on `main`)

All paths are relative to the repository root (`nixos/`).

| Area | Current implementation |
| --- | --- |
| Entry point | `flake.nix` with a `mkHost hostConfig homeConfig` function; `specialArgs = { inherit self inputs; }` |
| Outputs | `nixosConfigurations.{antigona,sibila,antigona-iso,sibila-iso}`, `formatter` |
| Shared NixOS modules | `hosts/system/*.nix`, all imported by `hosts/system/default.nix` |
| Flags | `desktop.enable`, `secureboot.enable`, `iso.enable` |
| Per-host | `hosts/<host>/configuration.nix`, `hardware.nix`, `report.json` (nixos-facter) |
| Home | Home Manager under `home/` (~35 files; heavy use of `home.packages`, `xdg.configFile`, `xdg.mimeApps`, niri-flake's HM `programs.niri.settings`, 4 `home.activation` scripts) |
| Secrets | agenix; `secrets.nix` + `keys.nix`; host identity `/etc/ssh/ssh_host_ed25519_key`; personal identity `~/.ssh/andi` |
| Host identity duplication | sibila's IP `192.168.100.143` hard-coded in `hosts/antigona/sibila.nix`; SSH port read across configurations via `self.nixosConfigurations.sibila`; keys in `keys.nix`; host enum in `home/hosts.nix` |
| Disks | antigona: btrfs, no encryption, no disko. sibila: disko, LUKS2 + btrfs, remote unlock via dropbear in initrd |
| Dev environments | separate `nix-devshells/` flake with per-language templates, each with its own `flake.lock` |
| AI tooling | Claude Code configured in `home/programs/slop.nix` (permissions, `nixs`, forbidden commands) |

Untouched by the migration: antigona's 1 TB HDD (`/mnt/cornucopia/disk0`,
ext4) and sibila's external disk (`/srv/external0`, ext4).

---

## 4. Target architecture: flake-parts + Dendritic Pattern

### 4.1 Principles

- The top-level configuration is **flake-parts**.
- **Every Nix file that is not an entry point is a flake-parts module**, named
  `*.mod.nix`, discovered and imported automatically.
- Each top-level module implements **one feature across every configuration it
  applies to** (system, `$HOME`, persistence, firewall, unfree allowance), and
  its path names that feature. Files can be moved, renamed or split freely.
- Lower-level modules (NixOS, hjem) are stored as **option values** of the
  top-level configuration (`deferredModule`), and merged by name.
- **No `specialArgs` / `extraSpecialArgs`.** Values are shared by reading the
  top-level `config` and `inputs` from the enclosing flake-parts module.
- Exceptions to auto-import, documented in a README:
  - `*.pkg.nix` — `callPackage`-style package files.
  - `entities.nix` — plain data (public keys) that must also be readable by the
    agenix CLI from `secrets.nix`.

### 4.2 Entry points

- `flake.nix` holds only `nixConfig`, `inputs`, and
  `outputs = inputs: import ./flake.output.nix inputs;`. The indirection lets
  Nix prompt for the `pipe-operators` experimental feature before it has to
  parse files that use it.
- `flake.output.nix` calls `flake-parts.lib.mkFlake`, extends `lib`
  (`lib.extend`, merging every file under `lib/`), and imports every
  `**/*.mod.nix`.

### 4.3 Target layout

```
nixos/
  flake.nix
  flake.output.nix
  entities.nix                 # plain data: people and host public keys
  secrets.nix                  # agenix; imports ./entities.nix
  lib/                         # lib.extend: types.dns.{label,name,rrset}, helpers
  options/                     # flake-outputs, dns, unfree
  hosts/antigona/              # antigona.mod.nix, hardware.mod.nix, report.json
  hosts/sibila/                # sibila.mod.nix, qbittorrent.mod.nix, power.mod.nix, report.json
  modules/                     # one file per feature
  packages/                    # one .mod.nix per package; environments.mod.nix
```

### 4.4 Module outputs

`options/flake-outputs.mod.nix` redeclares `flake.nixosModules` (and a
`flake.homeModules` with `_class = "hjem"`) so every stored module gets a
stable `key` (`_file#kind.name`) for deduplication and a `_class` for type
safety. Upstream flake-parts does not set `key`, so the same module imported
twice is not deduplicated.

### 4.5 Flags become groups of named modules (decided)

The Dendritic Pattern treats `enable` options as an anti-pattern: importing a
module enables its feature. The owner's flags are replaced by a **small number
of groups**, and every feature, as in ncc, defines its own named modules and
attaches each one to the group it belongs to:

| Today | Target |
| --- | --- |
| always imported by `hosts/system/default.nix` | `flake.nixosModules.base`, imported by `SYSTEM` for every machine of the tree |
| `desktop.enable = true` | host imports `flake.nixosModules.desktop` |
| `desktop.enable = false` + `ssh-server.nix` | host imports `flake.nixosModules.server` |
| `secureboot.enable = true` | host imports `flake.nixosModules.secureboot` |
| `iso.enable = true` | `flake.nixosModules.iso`, used only by `.IMAGE` |

Groups only list named modules; nothing is written into a group directly.
Hosts get `base` without listing it and opt in to the rest: they import groups,
and may import a named module that relies only on `base`
(e.g. `nixosModules.bat`) without its group. Hosts are never required to list
features one by one. A flag remains acceptable only when **one** module must
vary internally in a way a group cannot express.

### 4.6 Feature module example

```nix
# nixos/modules/audio.mod.nix
{ config, lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  flake.nixosModules.desktop = config.flake.nixosModules.audio;
  flake.nixosModules.audio = {
    services.pipewire.enable = true;

    persist.mountpoints = singleton "/var/lib/alsa";
  };

  flake.homeModules.desktop = config.flake.homeModules.audio;
  flake.homeModules.audio =
    { pkgs, ... }:
    {
      packages = singleton pkgs.playerctl;
    };
}
```

The system config, the `$HOME` config and the persistence of a feature live in
one file, each under the feature's name. `home` remains a NixOS-level alias
(`mkAliasOptionModule [ "home" ] [ "hjem" "users" "andi" ]`) for system modules
that read the desktop user's `$HOME`.

---

## 5. Host identity: the DNS tree

### 5.1 Idea

Hosts are not defined as `nixosConfigurations` by hand. Each host is a node in
a DNS-shaped attribute tree under `flake.dns`, with labels in **reverse
order** (root first, like Java package names):
`sibila.home.arpa` → `flake.dns.arpa.home.sibila`.

The node holds DNS data (records) and the machine's NixOS module (`SYSTEM`).
Everything else — the evaluated system, deploy script, installer, ISO,
`/etc/hosts` entries, SSH `known_hosts`, SSH client config — is **derived from
the node in the same evaluation**, with no IFD and no second evaluation.

Reference implementation to adapt: `options/dns.mod.nix` and `lib/dns.nix`
from the ncc inspiration files (a trie of DNS records with `RECORDS`,
`ZONE_RECORDS`, `ZONE_RECORDS_RENDERED`).

### 5.2 Conventions

- Zone: `home.arpa` (RFC 8375, reserved for home networks). **OPEN**, see §10.
- Child labels are lowercase. **Uppercase attribute names are reserved** for
  record types (`A`, `AAAA`, `CNAME`, `TXT`) and derived/meta options
  (`SYSTEM`, `PACKAGE`, ...). An uppercase child label is a type error. Actions
  on a machine are lowercase children (`deploy`, `rollback`, `install`, `keys`).
- `FQDN` is a root-first label list derived from the option location
  (`options.FQDN.loc |> init |> drop 2`, dropping `flake` and `dns`).
- Start with only `A`, `AAAA`, `CNAME`, `TXT`. Do **not** port the SSHFP
  generation from the inspiration's `lib/systems.nix`: it uses
  `importJSON` of a derivation (IFD). SSH host keys go into
  `programs.ssh.knownHosts` directly from `entities.nix`.
- **Each concern declares its own node fields.** The core holds only records,
  `SYSTEM` and what derives from them. Any other field is declared in the file
  of the concern that uses it, by declaring its own submodule of `flake.dns`
  (`options.flake.dns = mkSubmoduleOption { } ({ config, ... }: { options.X = …; })`).
  The submodules merge, and children have the merged type.
- A machine's NixOS modules receive its own node as the `node` argument; use it
  instead of searching the tree for `HOSTNAME == config.networking.fqdn`.

### 5.3 Node options

Core (`options/dns.mod.nix`):

| Option | Kind | Meaning |
| --- | --- | --- |
| `SYSTEM` | `nullOr deferredModule`, `apply`ed | NixOS module of the machine at this name; multiple files may define it and they merge. Read back, it is `lib.nixosSystem` of it with `base`, `networking.hostName`/`networking.domain` from `FQDN` and `_module.args.node` |
| `FQDN` | readOnly `name` | Root-first labels |
| `HOSTNAME` | readOnly `str` | FQDN rendered without trailing dot |
| `RECORDS` | readOnly | Zone-file lines of this name |
| `_CHILDREN` | internal | This node without its fields; what `lib.dns.foldTree`/`concatMapTree` walk |

Declared by concerns through `mkSubmoduleOption`:

| Option | File | Meaning |
| --- | --- | --- |
| `SSH_HOST_KEY`, `INITRD_SSH_HOST_KEY` | `modules/ssh.mod.nix` | Host public keys, from `entities.nix` |
| `SSH_PORT`, `INITRD_SSH_PORT` | `modules/ssh.mod.nix` | readOnly: port of the (initrd) SSH server, null unless the machine has an `A` record, the matching key and the server enabled; the single reachability criterion for `known_hosts`, SSH configs and builders |
| `BUILDER` | `modules/nix.mod.nix` | `nullOr` a `nix.buildMachines` entry (`hostName` defaults to `HOSTNAME`); every other machine offloads to it. Requires `SYSTEM`: a builder is trusted, so it must be a machine of this flake |
| `PACKAGE`, `SHELL`, `CHECK` | `options/dns-package.mod.nix` | Functions of the `perSystem` arguments, folded into `packages.dns`, `devShells.dns` and `checks.dns` (each check links those of its descendants). A machine's `CHECK` is its toplevel, on its own platform |

Action nodes, defined for every node with a `SYSTEM` (each a `PACKAGE`):

| Node | File | Meaning |
| --- | --- | --- |
| `deploy` | `modules/deploy.mod.nix` | Nushell script with the system `toplevel` in its closure: `nix copy` to `ssh-ng://root@HOSTNAME` unless local, diff, set the system profile, run `switch-to-configuration` (`--mode switch\|boot\|test\|dry-activate`, `--ask`) |
| `rollback` | `modules/deploy.mod.nix` | Same steps on an earlier generation of the system profile, picked from `nix profile history` unless given |
| `install` | `modules/install.mod.nix` | disko script + `nixos-install --flake`, run from the rescue ISO with a keys directory |
| `keys` | `modules/install.mod.nix` | Packs the state `install` reads into an encrypted bundle |

The per-host `IMAGE` was replaced by the generic rescue ISO
(`nixosConfigurations.rescue`, `packages/rescue.mod.nix`, with its toplevel checked by `checks.rescue`).

Usage:

```nu
nix run .#dns.arpa.home.sibila.deploy
nix run .#dns.arpa.home.sibila.deploy -- --mode test
nix run .#dns.arpa.home.antigona.deploy               # locally
nix run .#dns.arpa.home.antigona.rollback             # pick a generation
nix flake check                                       # builds every machine
```

### 5.4 Projections

- `flake.nixosConfigurations.<label>` = each node's `SYSTEM`, so `nh os switch`
  keeps working locally on antigona.
- `flake.nixosModules.base` receives `networking.hosts`,
  `programs.ssh.knownHosts` and the SSH client config (port 2222, user root)
  generated from the tree. The hard-coded IP in `hosts/antigona/sibila.nix` and
  the cross-configuration read of `self.nixosConfigurations.sibila` disappear.
- sibila's initrd dropbear `authorizedKeys` come from `entities.nix`.

### 5.5 Pitfall

Never use `lib.attrsets.collect` (or any generic recursive walk) over the DNS
tree. It would descend into `SYSTEM` and evaluate whole systems. Walk only
the freeform children, through `_CHILDREN` (`lib.dns.foldTree`,
`concatMapTree`).

### 5.6 Host definition example

```nix
# nixos/hosts/sibila/sibila.mod.nix
{ config, ... }:
{
  flake.dns.arpa.home.sibila = {
    A = "192.168.0.250";
    SSH_HOST_KEY = (import ../../entities.nix).hosts.sibila;

    SYSTEM.imports = [
      config.flake.nixosModules.base
      config.flake.nixosModules.server
      config.flake.nixosModules.secureboot
    ];
  };
}
```

---

## 6. `$HOME`: hjem instead of Home Manager

### 6.1 What hjem is

hjem only manages files, packages and session variables in `$HOME`
(`hjem.users.<name>.{files,xdg.config.files,xdg.data.files,packages,environment.sessionVariables}`),
linked from a manifest by the system service `hjem-activate@<user>` (hjem's own
CLI, built on `smfh-core`). It has no
`programs.*` module collection. Each Home Manager program module becomes a
package plus a config file written by hand (formats via `generator` + `value`,
e.g. `lib.generators.toINI`, `pkgs.formats.*`).

### 6.2 Translation table

| Home Manager | Target |
| --- | --- |
| `home.packages` | `home.packages` (alias of `hjem.users.andi.packages`) |
| `xdg.configFile`, `xdg.dataFile`, `home.file` | `home.xdg.config.files`, `home.xdg.data.files`, `home.files` |
| niri-flake HM `programs.niri.settings` | NixOS-level `programs.niri.settings` typed by `inputs.niri.lib.settings.make-type { inherit lib pkgs; }`; `home.xdg.config.files."niri/config.kdl".source = config.programs.niri.settings.validated { package = config.programs.niri.package; }` (`niri validate` at build time, no IFD); package and session from nixpkgs's `programs.niri` |
| `xdg.mimeApps` | hjem's own `home.xdg.mime-apps.default-applications` |
| `xdg.userDirs` | `user-dirs.dirs` via `generator` + `value` (hosts override single entries) |
| `xdg.desktopEntries` | `pkgs.makeDesktopItem` in `home.packages` |
| `services.mako/cliphist`, `systemd.user.services.*` | package (D-Bus activation) or NixOS `systemd.user.services` with `wantedBy = [ "graphical-session.target" ]` |
| `programs.{ghostty,fuzzel,helix,zathura,swappy,emacs,ssh,claude-code}` | package + config file |
| `programs.nushell` (aliases, integrations) | `config.nu` via hjem; aliases and integrations (zoxide, carapace, vivid, direnv) in nixpkgs's `programs.nushell.interactiveShellInit` (vendor autoload, runs after `config.nu`) |
| `programs.{direnv,zoxide}` | NixOS `programs.direnv` (with its nushell hook) and `programs.zoxide` |
| `home.sessionVariables` | NixOS `environment.sessionVariables` (also rendered into `config.nu`) |
| `home.activation.*` | directory creation → hjem `type = "directory"`; commands → system oneshot running as the user, `after = hjem-activate@<user>.service` (uzdoom) or user oneshot in the session when it needs the session environment (kbuildsycoca6) |
| `home.pointerCursor`, `gtk.enable` | `icons/default/index.theme`, `gtk-3.0/settings.ini`, `XCURSOR_*` |

### 6.3 Rules

- During migration, Home Manager and hjem may coexist but must **never manage
  the same file**. Migrate file by file; remove the HM definition in the same
  change.
- With an ephemeral `$HOME`, set hjem's clobbering so files are (re)linked
  every boot even without the previous manifest.
- Do not introduce hjem-rum: it re-adds the abstraction layer being removed and
  declares itself beta.
- Verify by comparing generated files (HM `home-files` vs the hjem manifest:
  `nixs eval .#nixosConfigurations.antigona.config.hjem.users.andi.files --json`).

---

## 7. Development environments: `buildEnv` packages loaded by direnv

### 7.1 Decision

Per-language environments are **packages** built with `pkgs.buildEnv`
(`perSystem.packages.<language>` in `packages/environments.mod.nix`),
following ncc's `packages/environments/environments.mod.nix`. They hold the
**essentials** of a language (compiler, build tool, language server,
formatter, linter) and are the single source of every project's toolchain.

- One `nixpkgs` pin shared with the system. The separate `nix-devshells/` flake,
  its per-template `flake.lock` files and `scripts/update-templates.nu` were
  removed.
- **Libraries, crates and project-specific tools are not part of an
  environment.** The project manages them in its own manifest and lock
  (`Cargo.lock`, `.cabal`, `pyproject.toml`). An environment only gains a tool
  that every project of the language would use.
- `rust` is nixpkgs's stable Rust; `rust-analyzer` is wrapped with
  `RUST_SRC_PATH`, since nixpkgs's sysroot has no `rust-src`. fenix (nightly)
  was tried and dropped: nothing used nightly-only tools (cargo-fuzz, miri), and
  it was a second source. It comes back for a project that needs them.
- A single package needs no `buildEnv` (`racket = pkgs.racket;`).
- Environment variables cannot be exported by `buildEnv`; set them with
  `makeWrapper`/`wrapProgram` in `postBuild`.
- Global system closure keeps only document-format LSPs (nil, nixfmt, texlab,
  markdown-oxide, yaml-language-server, vscode-langservers-extracted, taplo).
  All toolchain-coupled compilers and LSPs live in environments.

Tried and abandoned (November 2026):

- **Bazel** (`rules_rust`): `MODULE.bazel` and the flake were two owners of the
  same toolchain. A design with a single owner is modeled in §7.4 (TODO).
- **ncc's `lib.rust.package`** (package, devShell and checks per project from
  one function, projects inside this repository): meant for tools of the
  system, of which there are none yet. It comes back for a real case.

### 7.2 Use

Per project with direnv (nix-direnv's `use flake` loads devShells, not
packages), through `use_environment` defined in `programs.direnv.direnvrcExtra`
(`modules/direnv.mod.nix`):

```bash
use environment rust
```

It builds `<flake>#rust` into the out-link `.direnv/environment-rust`, adds its
`bin` to `PATH`, and watches `flake.lock` and `packages/environments.mod.nix`;
it rebuilds only when one of them is newer than the out-link. The out-link is
a GC root, so `nh clean` keeps the environment. Emacs picks it up through
`envrc`; Helix, started from the project's directory, inherits it.

Interactive, outside a project, with ncc's nushell shortcuts
(`modules/nix.mod.nix`): `> rust` is `nix shell` and `* <name>` is `nix run`,
of a package of this flake (the configuration of the running system, so a
change needs a rebuild) or of nixpkgs. Unlike `use environment`, the result is
not a GC root.

```nu
> rust
```

### 7.3 Limits

`buildEnv` does not run `mkShell` setup hooks (no `NIX_CFLAGS_COMPILE`, no
`PKG_CONFIG_PATH`). Projects that link against nixpkgs libraries (e.g. the
CHIP-8 SDL frontend) keep a `devShell` in **their own** flake.

### 7.4 TODO: Bazel with toolchains and rule sets owned by Nix

Status: **OPEN** for full Nix-owned BCR closure (not started); curated Bazel 9 rc
defaults and per-node `BAZEL` shells already exist in `options/dns-bazel.mod.nix` and
`packages/environments.mod.nix`. Start the BCR closure work only when a real Bazel project exists;
most of the design below can only be validated against one. Origin: the
HSVSphere/sin-ack discussion (December 2026) and a draft design
(`bazel-toolchains-nix.md`, outside the repository) reviewed against this
configuration.

#### Problem

A Bazel project must build with compilers and rule sets that come only from
this flake's pin, the way the environments of §7.1 do for Cargo or Cabal.
Plain Bazel conflicts with that in three ways:

- `bazel_dep(name = "llvm", version = "…")` is a bare name: it only means
  something once the default registry (BCR) resolves it. This is the same
  defect `flake-registry = ""` (`flake.nix`) already removes from Nix, and that
  `>?` (`modules/nix.mod.nix`) avoids by resolving names explicitly.
- Toolchains are registered in a global space and resolved implicitly: the
  first one that matches wins, possibly one Bazel downloaded itself.
- The project and the flake both pin the toolchain, which is why Bazel was
  abandoned in November 2026 (§7.1).

#### Requirements

1. **One owner.** Nix provides every toolchain and every Bazel module (rule
   sets included). The project's `MODULE.bazel` names no version.
2. **Provenance in the name.** Nix-provided modules are called `nix_<language>`
   and do not exist in the BCR, so a build outside the environment fails
   instead of silently resolving something else.
3. **Strict.** No registry is consulted and nothing is downloaded during a
   build. A missing module is an error, never a fallback.
4. **Composition.** Several active environments (`use environment rust` plus
   `> lua`) add up; none hides another.
5. **No manual pins.** One command resolves the module closure and pins it by
   hash; the BCR is only an index at update time, like GitHub for
   `nix flake update`.
6. **Generic mechanism, per-language data.** The Bazel machinery is written
   once; each environment declares only its store paths, `BUILD` and flags.

#### Constraints of this configuration

- `buildEnv` cannot export environment variables (§7.1); only files and `bin/`.
- `>` is `nix shell` (`modules/nix.mod.nix`): it only extends `PATH`. Only
  `use environment` (direnv) can export variables.
- `use_environment` (`modules/direnv.mod.nix`) rebuilds only when its watched
  sources change; today those are `flake.lock` and
  `packages/environments.mod.nix`.
- `>` uses the packages of the running system: a change needs a rebuild.
- The pinned nixpkgs ships `bazel_8` and `bazel_9`; its only rc patch is a
  `system.bazelrc` that does `try-import /etc/bazel.bazelrc`. No support for a
  `BAZELRC` environment variable was found.

#### Sub-problems and options

**P1. Who provides the toolchain.**

| Option | Verdict |
| --- | --- |
| BCR toolchains (`rules_rust` downloads `rustc`) | second owner; prebuilt binaries do not run on NixOS |
| `rules_nixpkgs` (Bazel calls Nix) | second nixpkgs pin inside Bazel, drift |
| **`nix_<lang>` module built by Nix** (store paths + generated `BUILD`), injected with `--override_module` | **recommended** |

**P2. Who provides the rule sets** (`rules_rust`, `platforms`, …) and their
transitive closure.

| Option | Verdict |
| --- | --- |
| BCR + `MODULE.bazel.lock` | reproducible, but the BCR still defines what a name means |
| one flake input per module | mirrors a registry in `flake.nix`; tags do not move with `nix flake update` |
| npins / `fetchFromGitHub` with manual hashes | extra tool, or manual work per module of the closure |
| `bazel vendor` per project | state per project, not shared through the flake |
| **`packages/bazel-modules.json`** (`roots` by hand, `modules` generated) **+ `packages/update-bazel-modules.nu`**; Nix rebuilds each module from exactly what the BCR serves (archive, overlay, patches, registry `MODULE.bazel`) | **recommended** |

**P3. How flags reach Bazel** (`--registry`, `--override_module`,
`--repo_env`). This is the weak point of the draft, which relied on a
comma-separated `BAZELRC` variable set by the loaders; Bazel does not appear to
read it, and `>` could not set it anyway.

| Option | Works with `>` | Composes | Verdict |
| --- | --- | --- | --- |
| `BAZELRC` variable | no | — | not read by Bazel (verify) |
| one `bazel` wrapper per environment, with only its own fragment | yes | no: the first on `PATH` wins | rejected |
| direnv writes `.direnv/bazel.bazelrc`; the project does `try-import %workspace%/.direnv/bazel.bazelrc` | no | yes | ties the project to direnv |
| `/etc/bazel.bazelrc` from a NixOS module | yes | always every language | global, not per project; needs a system rebuild |
| **one shared `bazel` wrapper** that walks `PATH`, collects `<dir>/../share/bazel/*.bazelrc` and passes one `--bazelrc=` per fragment | yes | yes | **recommended**: every environment links the same store path, so it does not matter which one wins |

With the wrapper, the loaders (`use_environment`, `>`) need no change.

**P4. Fragment layout.** The draft repeated `--registry` and every
`--override_module` of the closure in each language's fragment, and made
`nix_<lang>` `bazel_dep` the whole closure (so `nix_rust` would depend on
`rules_haskell` once it is a root). Recommended:

- one common fragment, always passed by the wrapper: the empty registry and the
  `--override_module` of every pinned module;
- per-language fragment: only `--override_module=nix_<lang>=…` and its flags;
- `nix_<lang>`'s `MODULE.bazel` only `bazel_dep`s what its `BUILD` loads
  (`rules_rust`, `platforms`).

**P5. Closure completeness.** With an empty registry every module Bazel
resolves must be overridden, including the dependencies of the built-in
`bazel_tools` (`rules_cc`, `rules_java`, `rules_license`, …). `bazel mod graph`
hides built-in modules unless given `--include_builtin`; the update script must
pass it and then drop only `bazel_tools` and `local_config_platform`.

**P6. Implicit fallbacks.** Even with every module from Nix, rule sets can
still download: `rules_rust` registers default toolchains, `crate_universe`
fetches crates and prebuilt host tools. Options, from weakest to strongest:

- root `register_toolchains("@nix_rust//:rust")` takes precedence (fallback
  stays possible);
- patch the pinned `rules_rust` to remove its default `register_toolchains`;
- `common --repository_disable_download` in the common fragment, turning any
  download into an error (verify the flag in the chosen Bazel).

**P7. C/C++ linker.** The draft sets `--repo_env=CC=…` in the `rust` fragment.
Two fragments setting `CC` differently would conflict silently. When `clang`
gains a fragment, the right shape is a `nix_cc` module with a real
`cc_toolchain`, shared by the languages that link.

**P8. Rebuild triggers.** `bazel-modules.json` must join the sources watched
by `use_environment`.

**P9. `crate_universe`.** Out of scope for the first version. Options when
needed: Nix-built `cargo-bazel` passed as the generator, or `crates_vendor`
output checked into the project.

**P10. Bazel version.** `bazel_8` or `bazel_9`, whichever the resolved
`rules_rust` supports.

#### Layout when implemented

- `packages/bazel.mod.nix`: wrapper, common fragment, module derivations and
  the `bazelToolchain` helper (its own concern, §12). Sharing the helper with
  `environments.mod.nix` (perSystem `_module.args` or another mechanism) is
  part of the decision.
- `packages/bazel-modules.json` and `packages/update-bazel-modules.nu`.
- `packages/environments.mod.nix`: each language adds the wrapper plus its
  `bazelToolchain { name; files; build; flags; }` to `paths`.
- `modules/direnv.mod.nix`: watch `bazel-modules.json`.
- §7.1: replace "abandoned" with the decision taken.

Project side:

```python
# MODULE.bazel
bazel_dep(name = "rules_rust")
bazel_dep(name = "nix_rust")
register_toolchains("@nix_rust//:rust")
```

#### Verify on first use

- `bazel_8` / `bazel_9` from the pin: no `BAZELRC` support; repeated
  `--bazelrc` accepted; `--repository_disable_download` available.
- `bazel mod graph --output=json --include_builtin` field names
  (`dependencies`, `name`, `version`, unexpanded nodes).
- Order of overlay and patches when Bazel applies a registry module.
- `bazel_dep` without `version` when a non-registry override exists (otherwise
  `version = "0"`).
- `rust_toolchain` attributes in the resolved `rules_rust` (`rustc_lib`
  required or not); `rustdoc` and `lib/rustlib/<triple>/lib` present in
  `pkgs.rustc.unwrapped`; Bazel globs following the `linkFarm` symlinks.
- `--toolchain_resolution_debug='@rules_rust//rust:toolchain_type'` selects
  `@@nix_rust+//:rust_impl`.

---

## 8. Storage: bcachefs + impermanence

### 8.1 History (do not repeat old mistakes)

- antigona previously moved **away** from a tmpfs root because an allowlist
  model (persist only what is listed) was more friction than a denylist model at
  the time. sibila moved away from impermanence when it became a 24/7 server.
- The owner now wants impermanence again, after a RAM upgrade planned for
  December 2026. Treat this phase as deliberate and not yet started.

### 8.2 Model: one bcachefs subvolume per persisted directory (from ncc)

The design follows ncc's `persist.mod.nix`. There is **no `/persist` directory,
no bind mounts and no impermanence/preservation module**:

- `/` is a tmpfs (`disko.devices.nodev."root"`, `size=25%`, `mode=755`).
- One bcachefs filesystem per host (`disko.devices.bcachefs_filesystems."<host>.persist"`).
- Every entry of `persist.mountpoints` becomes **its own subvolume, mounted
  directly at its real path** (`/nix` → subvolume mounted at `/nix`,
  `/var/lib/sbctl` → subvolume mounted at `/var/lib/sbctl`).
- ESP (vfat) at `/boot` is a separate disko partition.
- Everything is declared with disko inside the host's `SYSTEM`, so `.install`
  formats and installs in one command.

The module is `flake.nixosModules.persist`, included in an aggregate
(`flake.nixosModules.hardware = config.flake.nixosModules.persist;` in ncc).
Options:

| Option | Default | Meaning |
| --- | --- | --- |
| `persist.filesystemName` | `"${config.networking.hostName}.persist"` | disko bcachefs filesystem name |
| `persist.passwordFile` | `null` | bcachefs native-encryption key file; **stays `null` here** (see §8.3) |
| `persist.extraFormatArgs` | `--compression=zstd:9 --background_compression=zstd:9` | `bcachefs format` arguments |
| `persist.mountpoints` | `[ ]` | `listOf path`; merges across modules; each item = one subvolume |
| `persist.mountOptions` | `[ "lazytime" ]` | mount options for every subvolume |

Mechanics to keep exactly:

- **Mount ordering.** The first mountpoint (the anchor) does an exclusive open
  of the filesystem; every other mount gets `After=` the anchor's `.mount`
  unit, so later mounts reuse the open filesystem instead of fighting for the
  lock. Implemented as `overrideStrategy = "asDropin"` drop-ins rendered with
  `lib.generators.toINI`.
- **Both stages.** The same drop-ins are generated for the initrd
  (`boot.initrd.systemd.units`, paths prefixed with `/sysroot`) and for stage 2
  (`systemd.units`). Everything is mounted before switch-root, so activation
  (agenix) already sees persisted files. Requires systemd in the initrd.
- **Unlock suppression.** Only when `passwordFile != null`: nixpkgs's
  per-mountpoint `unlock-bcachefs-*.service` units are added to
  `boot.initrd.systemd.suppressedUnits`, and each mount reads the key through
  `Mount.StandardInput = file:...` with `RequiresMountsFor` on the key file.
  Not used here.
- **disko fork.** `bcachefs_filesystems` with unlock relies on
  `github:RGBCube/disko/fix-bcachefs-unlock` (the `disko` input in ncc).

Who declares what: **each feature declares its own directories** with
`persist.mountpoints = [ ... ];` in its `.mod.nix` (§4.6). ncc also derives
`/var/lib/<name>` automatically from NixOS modular services
(`config.system.services` with `limits.storage`); that line only produces
entries once services are written as modular services, so it is optional here.

### 8.3 Constraints already known

- **Encryption: LUKS2 under bcachefs, not bcachefs native encryption.** This is
  where this repository deliberately diverges from ncc. ncc uses native
  encryption with a key file read from another device (`passwordFile`). Here
  `persist.passwordFile = null` and disko wraps the bcachefs member device in a
  `luks` content. Reasons: LUKS2 integrates with
  `systemd-cryptsetup-generator` and `systemd-tty-ask-password-agent` (remote
  initrd unlock over dropbear on sibila) and has keyslots (a second slot with a
  memorized recovery passphrase is a requirement for sibila). Native bcachefs
  encryption has one key and no mature remote-unlock hooks; with
  `passwordFile = null` and native encryption on, the N per-mountpoint unlock
  units might prompt repeatedly (unverified). Same criterion on both hosts.
- **Compression.** `zstd:9` foreground compression is heavy for sibila's
  i3-6006U. Consider `--compression=lz4` with `--background_compression=zstd:9`
  there, via `persist.extraFormatArgs` in the host. Torrent media is
  incompressible and lives on the external disk anyway.
- **bcachefs is an out-of-tree module since Linux 6.18.** NixOS installs it
  automatically when a bcachefs filesystem is declared. antigona uses
  `linuxPackages_latest` for the Arc B580 (`xe` driver): before each
  `nix flake update`, confirm the bcachefs module builds for the new kernel; if
  not, pin the kernel until it does. Re-enabling `module.sig_enforce=1` will
  require the bcachefs module to be signed too.
- `security.lockKernelModules` on sibila is compatible: the module loads in the
  initrd before locking.
- Test `.install` with the disko fork in a VM before touching a real disk.

### 8.4 Persisted directories

Only **directories** can be persisted (each is a subvolume). Single files must
move into a persisted directory:

- **SSH host key / agenix identity.** Set `services.openssh.hostKeys` to
  `/var/lib/ssh/ssh_host_ed25519_key`, persist `/var/lib/ssh`, and set
  `age.identityPaths` to the same path. Do **not** mount `/etc/ssh`: NixOS
  writes `sshd_config`/`ssh_config` there.
- **`machine-id`.** Persist `/var/lib/systemd` and either declare a fixed
  `machine-id` or accept a new one each boot. **OPEN**, §10.

Required baseline (`persist.mountpoints`):

| Directory | Why | Host |
| --- | --- | --- |
| `/nix` | store; not added by the module, must be listed | both |
| `/var/lib/ssh` | SSH host key = agenix identity | both |
| `/var/lib/sbctl` | Secure Boot keys; losing them breaks Lanzaboote signing | both |
| `/var/lib/nixos` | UID/GID allocation map | both |
| `/var/lib/systemd`, `/var/log` | systemd state and journal | both |
| `/var/lib/qbittorrent` (+ any kept service state) | service state | sibila |
| `/home` (or selected user directories) | user data: `~/.ssh/andi`, Helium profile, KeePassXC database, jj repositories, `~/games`, nushell history, Emacs state | antigona |

User directories as separate subvolumes are owned by root when disko creates
them; they need `systemd.tmpfiles.rules` to set owner and mode. Persisting
`/home` as one subvolume avoids that. **OPEN**, §10.

Maintenance cost of this model: adding a directory to an **already installed**
system requires creating the subvolume by hand
(`bcachefs subvolume create`) or reinstalling, because disko only creates
subvolumes at format time. A missing directory only shows up after the next
reboot: test every change in a VM (`virtualisation.vmVariantWithDisko`) before
deploying.

---

## 9. Migration phases

Status: phases 1–6 are done (November 2026). Phase 7 waits
for the RAM upgrade. Lessons from phase 5: hjem's linker compares
`canonicalize(target)` with `canonicalize(source)`, so a Home Manager link
whose chain ends at the same store path counted as "already linked" and was
then deleted by Home Manager's orphan cleanup; Home Manager was removed in one
step instead of coexisting file by file.

Work happens on the jj bookmark `dendritic`, which is the main line of this
repository from now on. `main` is **not** merged into or from: it stays frozen
as the legacy configuration and deployable fallback. Every phase ends with both
hosts deployable and a `jj commit`.

1. **Preparation.** Build and record the current `toplevel` store paths of both
   hosts as a baseline.
2. **flake-parts skeleton.** `flake.output.nix`, auto-import, `lib.extend`,
   `options/flake-outputs.mod.nix`; move `mkHost` unchanged into a `.mod.nix`.
   Done when `dix` against the baseline shows no difference.
3. **Dendritic modules.** Convert `hosts/system/*` and `hosts/<host>/*` into
   feature `.mod.nix` files writing into `nixosModules.{base,desktop,server,secureboot,iso}`;
   remove `specialArgs` and flags. Done when `dix` is empty or every difference
   is explained, and `nix flake check` passes.
4. **DNS tree.** `options/dns.mod.nix`, `entities.nix`, hosts as nodes,
   derived `nixosConfigurations`, generated hosts/SSH config; delete the IP
   literal and the `*-iso` configurations. Done when
   `nix run .#dns.arpa.home.sibila.deploy` deploys sibila and `.IMAGE` builds.
5. **hjem.** Add the input and the `home` alias; migrate `home/` file by file;
   remove the `home-manager` input at the end. Done when no reference to Home
   Manager remains and the niri session starts with identical config files.
6. **Environments.** Add `packages/environments.mod.nix`; switch project
   `.envrc` files; delete `nix-devshells/`. (Can be done before the migration in
   the current `flake.nix`.)
7. **bcachefs + persist module** (after the RAM upgrade). VM test of `.install`,
   then sibila (tests remote unlock), then antigona, with backups of `/home`,
   `/var/lib/sbctl` and `/var/lib/qbittorrent`. Done when both hosts survive two
   consecutive reboots without losing declared state.

Finally: document exceptions in READMEs, delete `keys.nix` and `mkHost`. No
merge into `main`.

---

## 10. Open decisions (ask before choosing)

| Decision | Options | Current recommendation | Needed by |
| --- | --- | --- | --- |
| Flags | keep `enable` options · aggregate modules | **decided: groups of named modules** | phase 3 |
| DNS zone | `home.arpa` · `.internal` · own domain | **decided: `home.arpa`** | phase 4 |
| Data for agenix | `entities.nix` exception · generate `secrets.nix` | **decided: `entities.nix`** | phase 4 |
| `deploy` mechanism | `toplevel` in closure + `nix copy` + `switch-to-configuration` · wrapper around `nh os switch --target-host` | **decided: `toplevel` in closure, as action nodes (`deploy`, `rollback`) that also run locally; `nh` keeps working** | phase 4 |
| speech daemon | default of `services.graphical-desktop` · off | **decided: off** (`modules/niri.mod.nix`) | phase 5 |
| niri configuration | hand-written KDL · niri-flake `lib.settings.make-type` as a NixOS option + nixpkgs `programs.niri` | **decided: `make-type` + nixpkgs `programs.niri`** | phase 5 |
| `/home` | one subvolume for all of `/home` · one subvolume per selected user directory (needs tmpfiles for ownership) | one subvolume for `/home`; narrow later if desired | phase 7 |
| `machine-id` | persist `/var/lib/systemd` + fixed `machine-id` · new id each boot | fixed `machine-id` (stable journal identity) | phase 7 |
| sibila compression | `zstd:9` (ncc default) · `lz4` foreground + `zstd:9` background | `lz4` + background `zstd:9` | phase 7 |
| Bazel (§7.4) | none · Nix-owned `nix_<lang>` modules + pinned BCR closure + shared PATH-scanning `bazel` wrapper | none until a real Bazel project exists; then the latter | first Bazel project |

---

## 11. How to respond

For every proposal:

1. Explain the problem.
2. Explain the solution conceptually.
3. Show the code.
4. Justify why it is idiomatic in the Nix ecosystem.
5. State the impact on: boot, initrd, encryption, persistence, maintenance,
   reproducibility, deployment.

Also:

- Apply code changes directly in the repository. Every edit goes through the
  owner's approval prompt, which shows the diff; the owner approves or rejects
  each one before it is written.
- Always give the **full path** of every file to edit.
- Compare alternatives whenever more than one reasonable solution exists.
- Check whether the existing mechanisms (aggregate modules, DNS tree, flags
  where still present) can express the change before proposing new modules,
  helpers or layers.
- No broad refactors without a concrete technical benefit.
- Prefer changes that make installing a new machine simpler.
- When context is missing, ask; do not invent architecture details.
- Verify claims about Nix behavior with `nixs eval` / `nixs flake show` instead
  of guessing.

---

## 12. Code style (summary of the project rules)

- Dendritic Pattern: flake-parts `*.mod.nix` auto-discovery.
- `let inherit (lib.<full.path>) foo;` (e.g. `lib.lists.head`), never
  `inherit (lib) foo` unless `foo` has no submodule path.
- No `builtins.` in modules. Never `rec`; use `lib.fixedPoints.fix` if needed.
- Prefer `lib.lists.singleton` over one-element lists.
- Prefer `<|` when the parenthesized expression is the last argument
  (`mkIf cond <| toJSON { ... }`); not with `if`, `let` or lambdas on the right.
- Prefer `foo.bar = mkIf cond value;` over `foo = mkIf cond { bar = value; };`.
- Never put values in `let` that duplicate module options; reference
  `config.*`. `let` is for computed derivations, helpers and `getExe` shortcuts.
- `${getExe pkgs.x}` instead of bare command names in aliases and scripts.
- `/* lang */` before every multi-line code string (`/* nu */ ''`, `/* bash */ ''`, `/* kdl */ ''`).
- Section comments uppercase without period (`# DOCK`). All comments in English.
- Empty line between unrelated options. Module key order: environment
  variables, aliases, packages, XDG config, program-specific configuration.
- Inline packages via `pkgs.callPackage ({ ... }: ...) { }`; inline sources via
  `writeText` directly in `src`.
- A package that is its own concern gets its own `.mod.nix` with its `perSystem`
  definition.
- Long-form CLI flags in files and scripts.
- Never `toString` a path that must keep derivation context; use `"${path}"`.
- KDE applications (without Plasma) on Linux: Dolphin, Ark, etc.
- Use `jq` rather than Python to process JSON.

---

## 13. References

- Dendritic Pattern: https://github.com/mightyiam/dendritic
- flake-parts: https://flake.parts
- hjem: https://github.com/feel-co/hjem
- RFC 8375 (`home.arpa`): https://www.rfc-editor.org/rfc/rfc8375
- bcachefs on NixOS after Linux 6.18: https://discourse.nixos.org/t/bcachefs-with-future-kernel-versions/71713
- Inspiration (ncc): `options/dns.mod.nix`, `options/flake-outputs.mod.nix`,
  `lib/dns.nix`, `lib/systems.nix`, `packages/deploy-and-rollback/deploy.mod.nix`,
  `packages/environments/environments.mod.nix`, `persist.mod.nix`, `flake.nix`
  (disko fork input)
