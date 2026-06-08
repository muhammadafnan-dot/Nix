# Lesson 7 — The Bootstrap Repo

> Consolidate the separate pieces (Lessons 5 + 6) into **one repo, one command, cloneable**. This is the lost-laptop story end to end. The runbook lives in [../config/BOOTSTRAP.md](../config/BOOTSTRAP.md).

## The goal

Before: two commands (`home-manager switch` + `darwin-rebuild switch`), a loose folder.
After: `rebuild` (one word) applies system + apps + user env, from a git repo anyone can clone.

## Step 1 — fold home-manager into nix-darwin

Make `darwin-rebuild` own the user config too. In the flake, replace the standalone `homeConfigurations` with home-manager pulled in as a darwin module:

```nix
darwinConfigurations."MacBookPro" = nix-darwin.lib.darwinSystem {
  modules = [
    ./darwin.nix
    home-manager.darwinModules.home-manager
    {
      home-manager.useGlobalPkgs = true;        # HM shares the system nixpkgs
      home-manager.useUserPackages = true;      # user pkgs into the system profile
      home-manager.backupFileExtension = "backup";
      home-manager.users.muhammadafnan = import ./home.nix;
    }
  ];
};
```

With `useGlobalPkgs`, you no longer construct a separate `pkgs` — drop the `let pkgs = ...` for the home config. After this, **ignore `home-manager switch`**; everything flows through `darwin-rebuild`.

### Gotcha: `homeDirectory ... is not of type 'absolute path'` (null)

Standalone HM reads `homeDirectory` from `home.nix`. As a *darwin module*, HM instead derives it from nix-darwin's user account (`users.users.<name>.home`) — which is undefined by default → `null` → type error. Fix by declaring the user in `darwin.nix`:

```nix
users.users.muhammadafnan = {
  name = "muhammadafnan";
  home = "/Users/muhammadafnan";
};
```

## Step 2 — one-word ergonomics

### A `rebuild` command (no shell-config edits)

Ship the full activation line as an inline package — lands on PATH, doesn't touch your `~/.zshrc`:

```nix
home.packages = [
  # ... your tools ...
  (pkgs.writeShellScriptBin "rebuild" ''
    exec sudo /run/current-system/sw/bin/darwin-rebuild switch \
      --flake "$HOME/workspace/nix/config#MacBookPro" "$@"
  '')
];
```

`writeShellScriptBin` is a nixpkgs builder that makes a derivation with a `bin/rebuild` script — a neat demo that "a package is just a derivation you can author inline." Full path inside because **`sudo` strips PATH**.

### PATH wiring: turn on nix-darwin's shell integration

After consolidation, user packages live in `/etc/profiles/per-user/<you>/bin` — which isn't on PATH unless nix-darwin manages the shell. Symptom: `rebuild: command not found` even after a successful switch. Fix in `darwin.nix`:

```nix
programs.zsh.enable = true;
```

- Manages **system** `/etc/zshrc` only (adds nix profile bins to PATH); backs up the old one to `/etc/zshrc.before-nix-darwin`.
- Does **not** touch your personal `~/.zshrc` — nvm/mise/prompt still load (it runs after `/etc/zshrc`).

Then open a **new terminal** so the new `/etc/zshrc` loads; `which rebuild` now resolves.

## Step 3 — git (the "clone" half)

```bash
cd ~/workspace/nix/config
git init
printf 'result\nresult-*\n' > .gitignore   # ignore nix build symlinks only
git add .                                    # CRITICAL — flakes only see git-TRACKED files
rebuild                                       # prove the repo still builds
git commit -m "Initial Nix config"
```

- **Tracked-files trap** (Lesson 4, for real): an untracked `.nix` file is invisible to the flake → `path does not exist`. `git add` before building.
- **Commit `flake.lock`** — it's the pin. `flake.nix` says "nixpkgs from unstable"; `flake.lock` says "specifically commit `331800d`." Both committed = a clone is byte-identical. Losing the lock loses reproducibility.
- Push **private** (it has your email + machine config; no secrets, but private is the right default).

## Step 4 — the bootstrap runbook

See [../config/BOOTSTRAP.md](../config/BOOTSTRAP.md). Fresh-Mac order (order matters):

```
0. xcode-select --install      (git)
1. Install Nix (Determinate)
2. Install Homebrew            (nix-darwin drives brew but doesn't install it)
3. git clone <repo> ~/workspace/nix/config
4. sudo nix run github:nix-darwin/nix-darwin#darwin-rebuild -- switch --flake .#MacBookPro
5. new terminal → `rebuild` works thereafter
```

The first activation uses the `nix run` bootstrap form because `darwin-rebuild`/`rebuild` don't exist yet.

## What it restores vs. doesn't (the honest slide)

| Restores | Does NOT restore |
|---|---|
| CLI tools + versions | secrets (SSH/GPG keys, tokens) |
| git/editor/shell config | app data/state (logins, history, DBs) |
| macOS system defaults | licenses / signed-in sessions |
| GUI apps (casks) | `~/Documents` and other data |

> Framing: *Nix reproduces your **environment** deterministically; it doesn't replace **backups** for your data.* Future: bring secrets under Nix with [sops-nix](https://github.com/Mic92/sops-nix) or [agenix](https://github.com/ryantm/agenix).

## Final repo shape (current — flat is fine for one machine)

```
config/
├── flake.nix          # inputs + darwinConfigurations output
├── flake.lock         # the pin (committed)
├── darwin.nix         # system: defaults, homebrew, user account, zsh
├── home.nix           # user: git, packages, the `rebuild` command
└── BOOTSTRAP.md       # fresh-Mac runbook
```

Optional later refactor: split into `darwin/`, `home/`, `modules/` and `imports = [ ... ];` as it grows. Not needed yet — premature abstraction.

## Resources

- nix-darwin + home-manager integration: https://github.com/nix-darwin/nix-darwin#home-manager
- Example dotfile repos to crib from: https://github.com/topics/nix-darwin
- `writeShellScriptBin` & trivial builders: https://nixos.org/manual/nixpkgs/stable/#trivial-builder-writeShellScriptBin
- sops-nix (secrets): https://github.com/Mic92/sops-nix
