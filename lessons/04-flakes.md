# Lesson 4 — Flakes in Depth

> A flake is just a folder with a `flake.nix` that returns a set with two keys — `inputs` and `outputs` — plus a `flake.lock` that pins everything. All the depth is in those two keys.

## Why flakes exist (the problem they fix)

Before flakes, Nix used **channels**: a *mutable, per-machine* pointer to "current nixpkgs."

- Your machine's channel ≠ mine → not reproducible.
- A flake's dependencies were implicit → it could reach whatever nixpkgs you happened to have.

Flakes fix both:

1. **Inputs are explicit and pinned** in `flake.lock` (exact commit + hash).
2. **Evaluation is pure/hermetic** — a flake can't read arbitrary env vars, your channels, or untracked files.

That hermeticity is *why* a flake is reproducible where a bare `shell.nix` isn't.

> ⚠️ **Top beginner trap:** in a git repo, a flake only sees **git-tracked** files. A new file you haven't `git add`-ed is invisible (`error: path ... does not exist`). (A plain non-git folder doesn't hit this — it sees everything.)

## `inputs` — your pinned dependencies

Each input is a **flake reference**. URL shorthands:

```nix
inputs = {
  nixpkgs.url        = "github:NixOS/nixpkgs/nixos-unstable";  # a branch
  nixpkgs-pinned.url = "github:NixOS/nixpkgs/331800d";         # an exact commit
  home-manager.url   = "github:nix-community/home-manager";
  local.url          = "path:./some/local/flake";             # a path
};
```

The critical one for multi-input configs — **`follows`** (deduplication). home-manager declares *its own* nixpkgs input; you force it to reuse yours so you don't evaluate two different nixpkgs:

```nix
inputs.home-manager.inputs.nixpkgs.follows = "nixpkgs";
```

Reads as: *"home-manager, use my nixpkgs, not your own."* You'll see this in every real config.

## `outputs` — what your flake produces

```nix
outputs = { self, nixpkgs, ... }: { ... }
```

A **function**. Its args are your inputs (by name) plus `self` (this flake). It returns a set, and Nix recognizes **well-known attribute names**, each consumed by a specific command:

| Output attribute | Consumed by | What it is |
|---|---|---|
| `devShells.<sys>.default` | `nix develop` | dev environments (Lesson 3) |
| `packages.<sys>.default` | `nix build`, `nix run` | buildable artifacts |
| `apps.<sys>.default` | `nix run` | a runnable command |
| `darwinConfigurations.<host>` | `darwin-rebuild` | a Mac system (Lesson 6) |
| `homeConfigurations.<name>` | `home-manager` | a user env (Lesson 5) |
| `nixosConfigurations.<host>` | `nixos-rebuild` | a NixOS machine |
| `formatter.<sys>` | `nix fmt` | code formatter |
| `overlays`, `lib`, `templates` | other flakes | reusable pieces |

> **Your lost-laptop bootstrap repo is just a flake whose outputs include a `darwinConfigurations.<your-mac>`.** Same schema you already know — bigger output.

## The `#` fragment selector

The part after `#` is a **path into a flake's outputs**:

- `nix run nixpkgs#hello` → in the nixpkgs flake, find `packages.<sys>.hello`.
- `.#default` → this flake (`.`), the default output.
- `nix develop` with no `#` → defaults to `.#devShells.<sys>.default`.

That's why the output paths in the table are shaped the way they are.

## The multi-system problem (and `flake-utils`)

Hardcoding `system = "aarch64-darwin"` works for one machine. Real flakes support Mac + Linux + Intel, and writing each `devShells.<system>` by hand is tedious. Helpers generate them:

```nix
inputs.flake-utils.url = "github:numtide/flake-utils";
outputs = { self, nixpkgs, flake-utils }:
  flake-utils.lib.eachDefaultSystem (system:
    let pkgs = nixpkgs.legacyPackages.${system}; in {
      devShells.default = pkgs.mkShell { packages = [ pkgs.jq ]; };
    });
```

`eachDefaultSystem` runs the function once per common system and assembles `devShells.<each>.default`. For a *personal Mac* bootstrap you don't need it (one system), but you'll see it everywhere — recognize it.

## The four commands worth knowing

```bash
nix flake show        # tree of all outputs this flake provides
nix flake metadata    # resolved inputs + locked revisions + last-modified
nix flake check       # evaluate & validate every output (your CI gate)
nix flake update      # re-pin all inputs to latest, rewrite flake.lock
```

Example on the Lesson 3 devshell:

```
$ nix flake show
path:/Users/you/workspace/nix/demos/devshell
└───devShells
    └───aarch64-darwin
        └───default: development environment

$ nix flake metadata
Description: Demo dev shell: node + python
Inputs:
└───nixpkgs: github:NixOS/nixpkgs/331800d (2026-05-31 16:09:29)
```

That single locked `nixpkgs` line is the flake's entire reproducibility surface.

## Resources

- Flakes — nix.dev: https://nix.dev/concepts/flakes
- Flake reference (inputs/outputs schema): https://nixos.org/manual/nix/stable/command-ref/new-cli/nix3-flake
- Practical flakes intro: https://zero-to-nix.com/concepts/flakes/
- flake-utils: https://github.com/numtide/flake-utils
- "Flakes aren't real and cannot hurt you" (great mental model): https://jade.fyi/blog/flakes-arent-real/
