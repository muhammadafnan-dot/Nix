# Lesson 0 — The Mental Model

> The single idea everything else is built on. If only one slide survives your talk, it's this one.

## The problem Nix exists to solve

Every package manager you've used mutates **shared global state**:

- `brew install node` → drops binaries in `/usr/local/bin`
- `pip install` → writes to a global (or venv) site-packages
- `npm i -g` → one global folder
- `nvm use 18` → flips a global symlink

Consequences:

1. **Conflicts** — two projects need different versions of the same thing; only one wins the global slot.
2. **Drift** — your machine accumulates state nobody fully tracks. *"Works on my machine"* is literally because your globals differ from mine.
3. **No real reproducibility** — `package-lock.json` pins your npm deps, but not node itself, not OpenSSL, not the C compiler underneath. The foundation is unpinned.

Nix attacks the root cause: **stop mutating global state. Never install into shared locations at all.**

## The core idea: derivations + the store

One mechanism does everything — the **derivation**, a pure function:

```
derivation : inputs → output
```

where **inputs = every dependency**, pinned by exact hash: source, compiler, libraries, build flags, *their* deps, all the way down. Nix hashes that whole input set and writes the output to:

```
/nix/store/<hash>-<name>/
```

The `<hash>` is computed from the inputs. Therefore:

- **Same inputs → same hash → same bytes**, on any machine, today or in 3 years. Reproducibility by construction.
- **Different versions → different hashes → different folders.** node 18 and node 22 coexist peacefully — no shared slot to fight over. Conflicts become *impossible*, not "managed."
- **Nothing is global.** Packages live isolated in `/nix/store`. Your "environment" is just symlinks pointing at specific store paths. Tear it down → store untouched → no drift.

This is why `nix run nixpkgs#hello` ran a program that `which hello` can't find — it executed straight from its store path, never touching your `PATH`.

### Two properties that make it hold

- **Purity** — a build can only see its declared inputs. Nix sandboxes it: no network, no home dir, no ambient state. You *can't* accidentally depend on something undeclared, so builds can't secretly differ between machines.
- **Laziness** — Nix only builds what's actually needed. You describe a huge world; Nix evaluates just the slice you ask for.

## "Nix" is 5 things wearing one name

Separating these kills 80% of beginner confusion:

| # | Thing | What it is |
|---|---|---|
| 1 | **Nix the language** | small, pure, lazy functional language; only describes builds/configs. JSON with functions. |
| 2 | **Nix the package manager** | the `nix` CLI + `/nix/store` + daemon. What you installed. |
| 3 | **Nixpkgs** | one giant repo: ~100k package definitions + the standard library. |
| 4 | **NixOS** | a Linux distro where the *whole OS* is one derivation. (Linux only.) |
| 5 | **Flakes** | modern project format: `inputs` (pinned) + `outputs` (produced), with `flake.lock` freezing versions. |

## Mental map to your world

| Your world | Nix |
|---|---|
| `nvm` / `pyenv` / `asdf` | one mechanism, any version, declaratively — versions can't collide |
| `package-lock.json` | `flake.lock`, but for the *entire* toolchain, not just npm deps |
| `Dockerfile` (for reproducibility) | derivations — cached, composable, content-addressed, no layers |
| Homebrew | the Nix package manager, but isolated, no global mutation |

## The one-sentence thesis (your talk's spine)

> **Nix makes building software a pure function of its fully-pinned inputs, stored content-addressed and isolated — so the same description produces the same result on any machine, forever, with no global state to drift.**

Everything else — dev shells, home-manager, the lost-laptop bootstrap — is just *applying that one idea* at different scopes.

## Resources

- Zero to Nix — "What is Nix": https://zero-to-nix.com/concepts/nix/
- Nix.dev — "What is Nix": https://nix.dev/concepts/
- The original thesis (Eelco Dolstra, deep but foundational): https://edolstra.github.io/pubs/phd-thesis.pdf
