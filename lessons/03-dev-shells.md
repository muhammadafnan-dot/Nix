# Lesson 3 — Dev Shells (your first real flake)

> The 80/20 win and the cleanest thing to demo. A project folder that gives *anyone* who runs one command the exact same toolchain — isolated, pinned, gone on exit.

## The goal

Replace `nvm` / `pyenv` / `brew` for per-project tools with a single declarative, pinned, shareable file. Clone the repo, run `nix develop`, get a byte-identical environment as everyone else on the team.

## Step 1 — a project is just a folder with `flake.nix`

```bash
mkdir -p ~/workspace/nix/demos/devshell
cd ~/workspace/nix/demos/devshell
```

No git required to start (though you'll commit `flake.nix` + `flake.lock` in real projects).

## Step 2 — `flake.nix`

```nix
{
  description = "Demo dev shell: node + python";

  # ONE input: the package collection, pinned to a branch.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  # outputs is a FUNCTION of your inputs, returning an attr set.
  outputs = { self, nixpkgs }:
    let
      system = "aarch64-darwin";                 # Apple Silicon Mac
      pkgs = nixpkgs.legacyPackages.${system};   # ~100k packages for that system
    in {
      # nix develop looks for exactly this path:
      devShells.${system}.default = pkgs.mkShell {
        packages = [
          pkgs.nodejs_22
          pkgs.python312
          pkgs.jq
        ];
        shellHook = ''
          echo "✓ devShell active — node $(node --version), $(python3 --version)"
        '';
      };
    };
}
```

## Step 3 — enter the shell

```bash
nix develop
```

First run:
1. **Generates `flake.lock`** — freezes the exact nixpkgs commit (e.g. `331800d`, 2026-05-31). This is the reproducibility guarantee.
2. **Downloads** the tools into `/nix/store` (cached forever after).
3. Runs your `shellHook`, prints the versions.

## Step 4 — see the isolation (the "whoa")

```bash
# inside the shell:
node --version      # v22.22.3 (from the store)
which node          # /nix/store/...-nodejs-22.../bin/node  — NOT /usr/local, NOT nvm
jq --version        # jq-1.8.1 (from the store)
exit

# back outside:
which node          # /Users/you/.nvm/versions/node/v18.18.0/bin/node — your nvm node, untouched
jq --version        # jq-1.7.1-apple — macOS system jq
```

**This is the whole pitch, proven live:**
- Inside: node 22 + jq 1.8.1 from Nix.
- Outside: nvm's node 18 and macOS's jq 1.7.1 are *exactly as they were*.
- The devShell injected tools onto `PATH` only for that shell, then handed control back cleanly. **No global mutation.**

### Talk contrast: nvm vs Nix devShell

| | nvm / pyenv | Nix devShell |
|---|---|---|
| State | mutates global symlinks | none — isolated per shell |
| Pinned for the team | no (each dev's machine differs) | yes (`flake.lock`) |
| Scope | just node | node + python + jq + *any* tool, one file |
| Cleanup | manual | automatic on `exit` |

## Real-world gotcha you'll hit: EOL packages are blocked

In 2026, `pkgs.nodejs_20` fails to build:

```
error: Refusing to evaluate package 'nodejs-20.20.2' ... marked as insecure
       This NodeJS release has reached its end of life.
```

This is a **feature** — Nix knows your toolchain's security status and refuses EOL runtimes by default. The right fix is to use a supported version (`nodejs_22` LTS, or `nodejs_24` latest), **not** the `NIXPKGS_ALLOW_INSECURE=1` / `--impure` override (that ships insecure software).

> Talk slide: *"Nix tells you when a dependency goes end-of-life and blocks it by default. Try that with Homebrew."*

## The declarative loop

- **Add a tool:** add one line to `packages`, re-run `nix develop` → it appears.
- **Remove a tool:** delete the line, re-run → it's *actually* gone, no orphaned files. (Convergence — Lesson 0.)
- **Change a version:** `nodejs_22` → `nodejs_24`, re-run → swapped. Versions never collide because each is a different store path.

## `flake.lock` — the reproducibility guarantee

```bash
cat flake.lock
```

Pins `nixpkgs` to an exact commit + `narHash`. Anyone who clones the folder and runs `nix develop` resolves the *same* commit → byte-identical tools. Commit `flake.nix` + `flake.lock` together — that pair **is** your team's pinned environment.

Update deliberately later:

```bash
nix flake update      # re-pin to newer nixpkgs, rewrite the lock (like `npm update` for the whole toolchain)
```

## Ergonomic upgrade: direnv (how people actually live in this)

Typing `nix develop` every time is friction. With **`direnv` + `nix-direnv`**, drop a `.envrc`:

```bash
echo "use flake" > .envrc
direnv allow
```

Now the shell **auto-activates when you `cd` into the folder** and deactivates when you leave. Zero ceremony. (Requires installing `direnv` — a later step.)

## Resources

- Zero to Nix — dev environments: https://zero-to-nix.com/start/nix-develop/
- nix.dev — declarative shell: https://nix.dev/tutorials/first-steps/declarative-shell
- Search packages (find names like `nodejs_22`): https://search.nixos.org/packages
- nix-direnv: https://github.com/nix-community/nix-direnv
