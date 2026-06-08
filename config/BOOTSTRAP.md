# Bootstrap — rebuild this Mac from scratch

> Lost/wiped/new laptop → identical machine. This is the "git clone for your laptop" runbook.
> Tools, CLI packages, macOS settings, and GUI apps come back from this repo. **Data and secrets do not** — see the bottom.

Estimated time: ~30–60 min (mostly downloads).

---

## What this repo restores

- All CLI tools + exact versions (ripgrep, bat, fzf, the `rebuild` command, …) — via home-manager
- Git config (`~/.config/git/config`) — via home-manager
- macOS system defaults (key repeat, dock, finder) — via nix-darwin
- GUI apps (iTerm, VS Code, …) — via nix-darwin → Homebrew casks
- Everything pinned by `flake.lock` → byte-identical to the source machine

## What it does NOT restore (intentionally — these aren't environment, they're data)

- **Secrets**: SSH keys, GPG keys, API tokens, `.env` files → restore from a password manager / encrypted backup. Never commit these.
- **App state/data**: Slack logins, browser history/profiles, local databases, `~/Documents`, etc. → backup / cloud sync.
- **Licenses & signed-in sessions** → re-auth manually.

---

## Fresh-Mac steps (in order — order matters)

### 0. Xcode Command Line Tools (gives you `git`)

```bash
xcode-select --install
```

### 1. Install Nix (Determinate)

```bash
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
```

Choose **Determinate Nix** (matches this config — `darwin.nix` sets `nix.enable = false` to defer Nix management to Determinate). Open a new terminal after.

Verify:

```bash
nix --version
```

### 2. Install Homebrew

nix-darwin drives `brew bundle` for GUI casks but does **not** install Homebrew itself, so it must exist first:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Follow its post-install note to add `brew` to your PATH (Apple Silicon: `eval "$(/opt/homebrew/bin/brew shellenv)"`).

### 3. Clone this repo

> ⚠️ The `rebuild` command in `home.nix` hardcodes the path `$HOME/workspace/nix/config`. Clone to that exact path, or edit `home.nix` to match where you cloned.

```bash
mkdir -p ~/workspace/nix
git clone <THIS_REPO_URL> ~/workspace/nix/config
cd ~/workspace/nix/config
```

### 4. Check the hostname matches the config

The flake defines `darwinConfigurations."MacBookPro"`. We pass it explicitly below, so the machine's actual hostname doesn't strictly need to match — but if you want bare `darwin-rebuild switch` (no `--flake .#name`) to work later, set it:

```bash
hostname -s     # if this isn't "MacBookPro", either pass --flake .#MacBookPro explicitly (we do)
                # or: sudo scutil --set HostName MacBookPro
```

### 5. First activation (bootstrap form)

`darwin-rebuild` / `rebuild` don't exist yet, so run nix-darwin straight from its flake. Needs `sudo` (activates the system):

```bash
sudo nix run github:nix-darwin/nix-darwin#darwin-rebuild -- switch --flake .#MacBookPro
```

This does one-time scaffolding (SSH host keys, `/etc`, launchd, firewall), installs your casks, and applies the home-manager config. It may back up `/etc/zshrc`, `/etc/bashrc` → `*.before-nix-darwin` (normal).

### 6. Open a new terminal — you're home

```bash
which rebuild     # /etc/profiles/per-user/<you>/bin/rebuild — now on PATH
rg --version      # your tools are back
```

From now on, apply any config change with one word:

```bash
rebuild
```

---

## Day-to-day usage (after bootstrap)

```bash
# edit ~/workspace/nix/config/{darwin,home}.nix, then:
rebuild                         # rebuild system + user in one shot
git -C ~/workspace/nix/config commit -am "change X"   # version it

nix flake update                # bump all inputs to latest, rewrite flake.lock
```

## Rollback (something broke)

```bash
darwin-rebuild --list-generations          # see system generations
sudo darwin-rebuild switch --flake .#MacBookPro --rollback   # previous generation
```

Every `rebuild` is a new generation; nothing is mutated in place, so you can always go back.

---

## Post-bootstrap manual checklist (the non-Nix stuff)

- [ ] Restore SSH keys (`~/.ssh/`) from secure backup; `ssh-add`
- [ ] Restore GPG keys if you sign commits
- [ ] Sign into apps (Slack, browsers, 1Password, etc.)
- [ ] Restore any `.env` / secret files
- [ ] Re-auth CLIs (`gh auth login`, cloud CLIs, `stripe login`, …)
- [ ] (Future) Bring secrets under Nix with [sops-nix] or [agenix] so even these are declarative

---

## Notes / known caveats

- **Determinate Nix vs nix-darwin**: `darwin.nix` sets `nix.enable = false` so nix-darwin doesn't fight Determinate over `/etc/nix/nix.conf`. Keep it.
- **`sudo` + PATH**: `sudo darwin-rebuild` can't find the binary by name (sudo strips PATH). The `rebuild` wrapper uses the full path to avoid this.
- **Homebrew `cleanup`**: currently `onActivation.cleanup = "none"` (additive — never removes undeclared brew packages). Switch to `"zap"` only once *every* app you want is declared, to make the machine exactly match the config.
- **Flakes only see git-tracked files**: after adding new `.nix` files, `git add` them or the build won't see them.
