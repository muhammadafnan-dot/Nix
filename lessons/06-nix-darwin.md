# Lesson 6 — nix-darwin (declarative macOS system)

> home-manager (Lesson 5) owns *your user* (`$HOME`). **nix-darwin owns *the machine*** — macOS `defaults` (key repeat, dock, finder), system packages, and **Homebrew casks** (GUI apps). It's a `darwinConfigurations.<hostname>` flake output, activated with `darwin-rebuild switch`. This is the layer that makes "reinstall my OS settings + apps on a fresh Mac" real.

## The critical caveat: Determinate Nix + nix-darwin

You installed **Determinate Nix**, which manages the Nix installation itself. nix-darwin *also* wants to manage Nix by default — they fight over `/etc/nix/nix.conf` and the daemon. One-line handshake in your config:

```nix
nix.enable = false;   # Determinate owns the Nix install; nix-darwin, hands off.
```

Without it, the first switch errors. (Good talk anecdote: "two tools both want to own Nix — here's the handshake.")

## Hostname

`darwin-rebuild` selects `darwinConfigurations.$(hostname -s)` when you don't specify. Check yours:

```bash
hostname -s          # e.g. MacBookPro  ← name the config attribute this
scutil --get LocalHostName   # may differ (e.g. Muhammads-MacBook-Pro-2); not what darwin-rebuild uses
```

Name the attribute to match `hostname -s`, and/or always pass `--flake .#<name>` explicitly.

## The flake output

Added alongside the home-manager output:

```nix
darwinConfigurations."MacBookPro" = nix-darwin.lib.darwinSystem {
  modules = [ ./darwin.nix ];
};
```

with the input:

```nix
nix-darwin.url = "github:nix-darwin/nix-darwin";
nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
```

## The system module (`darwin.nix`)

```nix
{ pkgs, ... }:
{
  nix.enable = false;                       # Determinate owns Nix (see above)
  nixpkgs.hostPlatform = "aarch64-darwin";  # nix-darwin reads platform from here
  system.primaryUser = "muhammadafnan";     # required for user-scoped settings/homebrew
  system.stateVersion = 5;                  # pins module defaults; errors tell you the right number

  environment.systemPackages = [ pkgs.coreutils ];   # system-wide (vs user-only home.packages)

  # Declarative macOS defaults — the visible win:
  system.defaults = {
    NSGlobalDomain.KeyRepeat = 2;
    NSGlobalDomain.InitialKeyRepeat = 15;
    dock.autohide = true;
    dock.mru-spaces = false;
    finder.AppleShowAllExtensions = true;
  };

  # Homebrew casks (GUI apps), driven declaratively:
  homebrew = {
    enable = true;
    onActivation.cleanup = "none";    # SEE TABLE BELOW
    onActivation.autoUpdate = false;
    casks = [ "iterm2" "visual-studio-code" ];
  };
}
```

## Bootstrap vs daily activation

**First time** (no `darwin-rebuild` yet) — `sudo` + `nix run`:

```bash
sudo nix run github:nix-darwin/nix-darwin#darwin-rebuild -- switch --flake .#MacBookPro
```

This does one-time scaffolding: SSH host keys, `/etc`, `/run`, launchd services, app firewall, fonts. It may back up `/etc/zshrc`, `/etc/bashrc` → `*.before-nix-darwin` (normal, reversible).

**After that** — edit `darwin.nix`, then:

```bash
sudo darwin-rebuild switch --flake .#MacBookPro
```

> ⚠️ **`sudo` strips PATH**, so `darwin-rebuild` (in `/run/current-system/sw/bin`) isn't found by name. Either use the full path `sudo /run/current-system/sw/bin/darwin-rebuild ...` or set up a shell alias (Lesson 7). The `$HOME ... not owned by you, falling back to /var/root` warning under sudo is expected and harmless.

## The single most important knob — `homebrew.onActivation.cleanup`

| Value | Behavior |
|---|---|
| `"none"` (start here) | Additive only — installs listed casks, **leaves everything else alone.** |
| `"uninstall"` | Removes any brew package **not** in your config. |
| `"zap"` | Removes them **and wipes their app data.** |

`"zap"` is the dream end-state (machine *exactly* matches config, nothing undeclared survives) — but on an existing machine it rips out everything you haven't declared yet. **Start `"none"`; graduate to `"zap"` only once every app you want is in the config.**

Declaring a cask you already have → `brew bundle` prints `Using iterm2` (no-op) and the app is now declaratively owned. On a fresh Mac, that same line *installs* it.

## nix-darwin does NOT install Homebrew itself

It drives `brew bundle` but assumes `brew` exists. Fresh-machine bootstrap order:

```
1. Install Nix (Determinate)
2. Install Homebrew
3. darwin-rebuild switch   ← installs casks
```

(Or use the `nix-homebrew` flake to manage the brew install declaratively too. Lesson 7.)

## Standard paths (read to debug, never type)

| Path | What it is |
|---|---|
| `/run/current-system` | symlink → active system generation |
| `/run/current-system/sw/bin` | system-wide binaries |
| `/etc/profiles/per-user/<you>/bin` | home-manager binaries |
| `/nix/store/...` | where everything actually lives |

## The three commands you live with

```bash
nix develop                                       # per-project shell (Lesson 3)
home-manager switch --flake .#<user>              # apply user changes (Lesson 5)
sudo darwin-rebuild switch --flake .#<host>        # apply system changes (Lesson 6)
```

## Resources

- nix-darwin repo + manual: https://github.com/nix-darwin/nix-darwin
- All `system.defaults` options: https://nix-darwin.github.io/nix-darwin/manual/index.html
- Searchable nix-darwin options: https://mynixos.com/nix-darwin/options
- nix-homebrew (manage brew declaratively): https://github.com/zhaofengli/nix-homebrew
- `defaults` settings reference (macOS): https://macos-defaults.com/
