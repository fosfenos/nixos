# Version Control

Never use `git`. Instead of `git add`, use `jj file track`.

# Development Rules

- Never `find /nix/store` or anything equivalent. Prefer using
  `nix flake archive --json`.
- Do not execute `nix flake archive --json` with commands that actually search
  over the result of that, as it forces the user to review every single time.
  Run `nix flake archive --json` once, then refer to its output literally in
  other, separate find commands. Not like `NIXPKGS=/nix/store/... rg $NIXPKGS`,
  not like `np=/nix/store/...; sed -n 258,275p "$np/lib/modules.nix"`,
  _literally_, without any variables.
- Never use non-new `nix` commands. Prefer `nix build` over `nix-build` and so
  on. Always prefer new (nix3) commands.
- Never use python to parse json if jq can do it fine, jq avoids permission
  prompts.
- Do not ever run `builtins.getFlake`, use flakerefs in the nix3 cli properly.
  `getFlake` copies the entire path to the nix store, which includes `target`
  dirs and is overall a waste of storage and time.

# Repository Architecture

The flake is organized into three strict layers:

- `lib/`: pure functions, types, and combinators (no module-system state).
- `options/`: flake-parts infrastructure and the `flake.dns` node schema (`*.mod.nix`).
- `dns/`: path-mounted reverse-DNS tree (`*.mod.nix` mounted via `lib.dns.mount`).

Rules for `dns/`:

- Directory and file segments are split on `.` to form root-first DNS labels (e.g. `arpa.home/sibila/`, `com.helix-editor.helix.mod.nix`).
- Segments starting with `_` are transparent and mount on the enclosing directory (e.g. `_zone.mod.nix`, `_hardware.mod.nix`, `_.mod.nix`).
- Mounted files receive `node` (this FQDN's evaluated config) alongside flake-parts args, and route upward with `PARENT` within their authority/zone boundary (no `ROOT`/`GLOBAL` escape hatch; schema and flake-level config belong in `options/`).
- FQDN reflects **authority/origin**, not merely the technology configured:
  - `dns/internal/`: this NixOS distribution's own decisions, configs, profiles (`base`, `desktop`, `server`), services (`service/`), dev environments (`env/`), and `rescue`.
  - External domains (`com.*`, `net.*`, ...): only canonical upstream entities (`SOURCE`, upstream `PACKAGE`).
  - `dns/arpa.home/` and `dns/arpa.in-addr.*`: LAN zones and managed hosts (`SYSTEM`).

# Nix Style Rules

- Prefer `lib.lists.singleton` over a single item list.
- Always `let inherit (lib.<path>) foo;` with full paths like `lib.lists.head`,
  never `inherit (lib) foo` unless `foo` has no submodule path.
- Always use the Dendritic Pattern (`*.mod.nix` auto-discovery under `options/` and `dns/`).
- Always prefer `${getExe pkgs.something}` over bare command names in shell
  aliases. Use `package = getExe pkgs.something` when there are multiple usages.
- Leave an empty line between unrelated options.
- Module key order: environment variables, aliases, packages, XDG config,
  program-specific configuration.
- Never put values in `let` bindings that duplicate module system options. If a
  value is set through `config.*`, always reference it through `config.*`. `let`
  bindings for hardcoded values that could be overridden via the module system
  are forbidden. `let` is fine for computed derivations, helper functions, and
  `getExe` shortcuts.
- Prefer destructuring attrset arguments when it improves clarity. Use
  `{ home, ... }:` instead of `value: value.home` where it makes sense.
- On Linux, use KDE applications (except Plasma). Dolphin over Thunar, Ark over
  xfce archive tools, etc. Intentional lightweight Wayland/Niri exceptions
  (to avoid Plasma bloat): `zathura`, `imv`, `swappy`, `pwvucontrol`, and
  `blueman`.
- Always put `/* lang */` before multiline code strings, e.g. `/* bash */ ''`.
- Category/section comments should be uppercase with no period, e.g. `# DOCK`,
  not `# Dock.`.
- Prefer setting individual options with `mkIf` over wrapping entire attrsets.
  Use `foo.bar = mkIf condition value;` not
  `foo = mkIf condition { bar = value; };` when possible.
- Inline package definitions should use `pkgs.callPackage` with destructured
  args, e.g. `pkgs.callPackage ({ stdenv, writeText }: ...) { }`.
- For inline source code in packages, use `writeText` directly in the `src`
  attribute rather than a separate `let` binding.
- If a package is its own concern (e.g. a custom tool or upstream build), put
  its `PACKAGE` definition on its own DNS node `.mod.nix` file separate from
  the internal module that configures it.
- Prefer `<|` (pipe-last) over parentheses when the parenthesized expression is
  the final argument to a function. E.g. `mkIf condition <| toJSON { ... }`
  instead of `mkIf condition (toJSON { ... })`. Does not apply when the
  parenthesized expression is not the last argument (e.g.
  `callPackage (...) { }`). Does not work with `if`, `let`, or lambda
  expressions on the RHS — those still need parentheses.
- Do not use `builtins.` in modules.
- Never use `rec` ever. Worst case, define a custom `fix`.
- Do not use shortform CLI arguments if longform exists in source files. It's
  only OK for interactive use. (and never when providing scripts to the user)
- Never use `toString` for paths that need to preserve derivation contexts.
  Always `"${path}"`.
