# Learning Nix → Tech Talk

Goal: understand Nix well enough to (1) give a tech talk and (2) build a **laptop-bootstrap config** — lose your Mac, clone a repo, run one command, get an identical machine back.

**Talk angle:** "git clone for your whole laptop." Reproducible environments via Nix.

How to use this doc — **learn, don't just run**:
- Go strictly **topic by topic, in order**. Don't skip ahead.
- Each topic = **concept → why it matters → understand every line → then type it yourself**.
- No pre-generated code. We write each file together only when we reach its topic, and you understand each piece before the next.
- Check a topic off only when you could re-explain it to someone else (that's your talk litmus test).

---

## Progress

- [x] **0. The mental model** — what "Nix" even is (5 things), the core idea → [lessons/00](lessons/00-mental-model.md)
- [x] **1. Install Nix** — Determinate installer, first commands → [lessons/01](lessons/01-install.md)
- [x] **2. The Nix language** — attribute sets, functions, `let..in`, derivations → [lessons/02](lessons/02-language.md)
- [x] **3. Dev shells** — `nix develop`, per-project tools (the 80/20 win) → [lessons/03](lessons/03-dev-shells.md)
- [x] **4. Flakes** — `inputs` + `outputs`, `flake.lock` (the pinning magic) → [lessons/04](lessons/04-flakes.md)
- [x] **5. home-manager** — declarative dotfiles + user tools → [lessons/05](lessons/05-home-manager.md)
- [x] **6. nix-darwin** — macOS system settings + GUI apps via brew → [lessons/06](lessons/06-nix-darwin.md)
- [x] **7. The bootstrap repo** — tie it together: clone → one command → machine → [lessons/07](lessons/07-bootstrap-repo.md) · [BOOTSTRAP.md](config/BOOTSTRAP.md)
- [x] **8. Talk prep** — slides, live demo, the honest tradeoffs → [TALK.md](TALK.md)

---

## 0. The mental model

**"Nix" is 5 things wearing one name** — separating them kills 80% of the confusion:

1. **Nix the language** — small, pure, *lazy* functional language. Only used to describe builds/configs. Think JSON with functions.
2. **Nix the package manager** — the CLI + the `/nix/store`. macOS + Linux. The part you use day one.
3. **Nixpkgs** — ~100k packages + the standard library. A giant GitHub repo of Nix code.
4. **NixOS** — a Linux distro where the whole OS is one declarative expression. (Linux only, not your Mac.)
5. **Flakes** — modern way to structure a project and *pin* its inputs. Like `package-lock.json` for your entire system.

**The one core idea — derivations:**
Everything is a pure function `inputs → output`. Inputs = *every* dependency pinned by exact hash (compiler, libs, flags). Output lands in `/nix/store/<hash>-<name>/`. Same inputs → same hash → same bytes, on any machine, any year. No global mutable state, no "works on my machine."

Mental map for a JS/Python dev:

| Your world | Nix equivalent |
|---|---|
| `nvm` / `pyenv` / `asdf` | one tool, any version, declaratively |
| `package-lock.json` | `flake.lock` — but for the *entire* toolchain |
| `Dockerfile` (for reproducibility) | derivations — cached, composable, no layers |
| Homebrew | Nix package manager |

**Declarative, not imperative:** a bash setup script *does* steps and drifts over time. A Nix config *describes the desired end state*; Nix computes the diff. Delete a line + rebuild → the tool is actually gone, not orphaned. That convergence is the whole pitch.

> Status: ✅ concept covered. No demo (nothing installed yet) — next topic installs.

---

## 1. Install Nix

**What install actually does to your Mac** (not a normal app):
1. Creates `/nix/store` — where every package/build output lives, hash-named. On macOS it's a **separate APFS volume** (root FS is read-only due to SIP).
2. Installs a **`nix-daemon`** background service (multi-user install) + a `_nixbld1..32` sandbox-build user pool.
3. Adds the `nix` CLI to `PATH` via shell init.
4. Enables flakes (`experimental-features = nix-command flakes`) — the official installer skips this; the Determinate one does it for us.

**Uninstall is clean + total** (everything lives in `/nix` + a couple config files):
```bash
/nix/nix-installer uninstall
```
Matters on a work laptop — no system pollution.

**Why Determinate installer:** flakes on by default · clean uninstall · robust macOS volume handling. Installs *standard upstream Nix*, not a fork.
⚠️ It may prompt: choose **upstream/vanilla Nix** (not "Determinate Nix") to match all tutorials.

**Install command** (asks for sudo; prints what it'll do — read that summary):
```bash
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
```
`-sSf` = silent/show-errors/fail-on-HTTP-error, `-L` = follow redirects, `| sh -s -- install` = run with the `install` subcommand.

**Then open a NEW terminal and verify:**
```bash
nix --version                # CLI works
nix run nixpkgs#hello        # fetch+run `hello` from nixpkgs — nothing installed, no trace left
```
`nix run nixpkgs#hello` = your first demo-able "whoa": ran a program with zero install footprint; it just lives in `/nix/store`.

**Resources:**
- Determinate installer (source + docs): https://github.com/DeterminateSystems/nix-installer
- Determinate install page: https://determinate.systems/
- Why a `/nix` volume on macOS: https://nixos.org/manual/nix/stable/installation/installing-binary#macos-installation
- Zero to Nix — install chapter: https://zero-to-nix.com/start/install/

## 2. The Nix language

Core mental shift: **everything is an expression that evaluates to a value.** No statements, no `for`, no `return`, no mutation. A `.nix` file = one expression. Like a computable JSON / spreadsheet formula.

**Primitives:** int/float `42 3.14` · string `"hi"` / `''multi-line''` · bool `true false` · `null` · **path `./foo`** (first-class type).
`if` is an **expression** (returns a value) → `else` is mandatory.

**1. Attribute sets `{ }`** — the heart of Nix. Like a JS object but:
- `=` not `:`, every pair ends with `;` (incl. last — #1 typo), keys are bare (`name` not `"name"`).
- unordered, keys auto-sorted. Access with `.`: `{a=1;}.a`.
- merge `//` (right wins, like spread): `{a=1;b=2;} // {b=9;}` → `{a=1;b=9;}`
- has-attr `?` / default `or`: `{a=1;} ? a` → true · `{a=1;}.b or "x"` → `"x"`
- `rec { w=10; area=w*w; }` → fields can reference each other (plain sets can't).
- **A flake / home-manager / NixOS config is all just one big nested attr set.**

**2. `let ... in`** — local bindings (like scoped `const`, order-independent): `let x=10; y=20; in x+y`.

**3. Functions** — `arg: body`. Call by juxtaposition: `(x: x+1) 5` → 6. Curry for multi-arg: `x: y: x+y`.
- **Attr-set args** (the important one): `{ name, age ? 0, ... }: name` — `?` default, `...` ignore extras.
- `{ config, pkgs, ... }: { ... }` **is every module.** Just a function taking a set, returning a config set.

**4. Lists** — space-separated, **no commas**: `[ 1 2 3 ]`. Ops via lib/builtins: `builtins.length`, `map`, `builtins.filter`, `builtins.elemAt`.

**5. `inherit`** — `inherit x;` = `x = x;` · `inherit (src) a b;` = `a=src.a; b=src.b;`. Boilerplate reducer.

**6. `with`** — dump a set into scope: `with pkgs; [ nodejs_20 git ]`. Handy in package lists; overuse hurts readability.

**7. Strings** — `"${name}"` interpolates (strings/paths only; ints need `toString`). `''...''` multi-line strips common indent (clean shell scripts).

**8. `import`** — `import ./x.nix` evaluates a file; `import ./f.nix { inherit pkgs; }` if it's a function. How big configs split across files. Paths are first-class.

**9. stdlib** — `builtins.*` (baked in: `toString`, `map`, `readFile`…) · `pkgs.lib.*` (real stdlib: `lib.mkIf`, `lib.optionals`, `lib.mapAttrs`).

**10. Derivations (the payoff)** — everything builds toward these (Topic 0 in code). Usually via builders:
```nix
pkgs.stdenv.mkDerivation { pname="myapp"; version="1.0"; src=./.; installPhase="..."; }
```
`$out` = the `/nix/store/<hash>-myapp/` output path. A package = a function returning `mkDerivation`. `mkShell` = a throwaway derivation that just puts `packages` on your `PATH`.

**Resources:**
- Nix language tutorial (official, hands-on): https://nix.dev/tutorials/nix-language
- Nix language reference: https://nixos.org/manual/nix/stable/language/
- builtins reference: https://nixos.org/manual/nix/stable/language/builtins
- `nixpkgs` lib functions (searchable): https://noogle.dev/
- A tour of Nix (interactive, in-browser): https://nixcloud.io/tour/

## 3. Dev shells
> TODO — `nix develop`, a `flake.nix` devShell with node+python+postgres. Replaces brew/nvm/pyenv.

## 4. Flakes
> ✅ See [lessons/04-flakes.md](lessons/04-flakes.md) — `inputs`/`outputs` schema, `follows`, the output-attribute table, `#` selector, `flake show/metadata/check/update`.

## 5. home-manager
> ✅ See [lessons/05-home-manager.md](lessons/05-home-manager.md) — `homeConfigurations` output, `programs.<tool>` vs `home.packages`, generations & rollback, API renames.

## 6. nix-darwin
> ✅ See [lessons/06-nix-darwin.md](lessons/06-nix-darwin.md) — `darwinConfigurations`, `nix.enable=false` (Determinate handshake), `system.defaults`, homebrew casks + `cleanup` safety.

## 7. The bootstrap repo
> ✅ See [lessons/07-bootstrap-repo.md](lessons/07-bootstrap-repo.md) + [config/BOOTSTRAP.md](config/BOOTSTRAP.md) — HM-into-darwin merge, `rebuild` command, `programs.zsh.enable` PATH wiring, git tracked-files, fresh-Mac runbook.

## 8. Talk prep
> ✅ See [TALK.md](TALK.md) — ~30-min slide-by-slide arc, two live-demo scripts (with exact commands), tradeoffs slide, anticipated Q&A, slide checklist.

---

## What the bootstrap CAN and CANNOT restore
(keep this honest — it's the sharpest question your audience will ask)

**Restores perfectly:** CLI tools + exact versions · shell/git/editor config · macOS system prefs · which GUI apps (via brew casks).

**Does NOT restore:** secrets (SSH keys, tokens — use [sops-nix]/[agenix] or a password manager, never commit) · app data/state (Slack login, browser history, local DBs) · licenses/sessions (re-auth manually).

Framing: *Nix reproduces your **environment** deterministically; it doesn't replace **backups** for your data.*

---

## Reference links
- Determinate installer: https://determinate.systems/
- Nixpkgs / package search: https://search.nixos.org/packages
- nix-darwin: https://github.com/LnL7/nix-darwin
- home-manager: https://github.com/nix-community/home-manager
- Zero to Nix (best beginner guide): https://zero-to-nix.com/
