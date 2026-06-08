# Lesson 1 — Installing Nix

> Installing Nix is not like installing an app. Understand what it does to your Mac before you run it.

## What "installing Nix" actually does

Four things:

1. **`/nix/store`** — where every package/build output lives, hash-named. On macOS the root filesystem is read-only (SIP), so the installer creates a **separate encrypted APFS volume** mounted at `/nix` (added to `/etc/fstab`).
2. **A build daemon** (`nix-daemon` / `determinate-nixd`) — a background service that performs builds for all users (multi-user install, the secure default). Plus a pool of sandbox build users (UID ~351–382).
3. **The `nix` CLI** — added to `PATH` via shell init + a `launchctl` plist.
4. **Flakes enabled** — `experimental-features = nix-command flakes` in `/etc/nix/nix.conf`. (The *official* installer skips this; the Determinate one sets it for you — the main reason to use it.)

## Why the Determinate Systems installer

| | Determinate installer | Official installer |
|---|---|---|
| Flakes enabled | ✅ out of the box | ❌ manual config |
| Uninstall | ✅ clean, one command | ⚠️ manual, fiddly |
| macOS volume handling | ✅ robust | ⚠️ historically flaky |

It installs **real Nix**, not a fork.

> ⚠️ **Heads-up:** recent versions default to installing **"Determinate Nix"** (their enhanced distribution) rather than vanilla upstream. It's still real Nix (e.g. Determinate Nix 3.21.0 wraps Nix 2.34.6), flakes work, and uninstall is clean. Fine for learning. If you specifically want vanilla upstream to match every tutorial byte-for-byte, the installer lets you choose.

## Install command

```bash
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
```

Reading it like a senior dev:
- `--proto '=https' --tlsv1.2` — enforce HTTPS/TLS 1.2 for the fetch
- `-sSf` — silent, but show errors and fail on HTTP errors
- `-L` — follow redirects
- `| sh -s -- install` — pipe to a shell, run the `install` subcommand

It asks for `sudo` (creating a volume + daemon + users) and **prints its full plan before doing anything** — read that plan; it's your "what it does to my Mac," confirmed live. Example plan steps you'll see: create encrypted APFS volume, create build users, configure the daemon, configure shell profiles.

## Verify (open a NEW terminal first, so PATH reloads)

```bash
nix --version                # CLI works, e.g. "nix (Determinate Nix 3.21.0) 2.34.6"
nix run nixpkgs#hello        # fetch + run `hello` from nixpkgs
```

`nix run nixpkgs#hello` printing `Hello, world!` is your first demo-able moment:
- It ran a program you never installed.
- `which hello` finds nothing — it executed from `/nix/store`, left zero trace.
- It silently needs flakes, so success also confirms flakes are enabled.

> Gotcha: if you paste a shell line that includes a `# comment`, zsh tries to run the `#` and errors `'#' is not a recognised command`. Harmless — just don't paste the comments.

## Uninstall (clean and total)

Everything lives in `/nix` + a couple of config files, so removal is complete — important on a work laptop, no system pollution:

```bash
sudo /nix/nix-installer uninstall
# (Determinate Nix may also expose: determinate-nixd / its own uninstaller)
```

## Resources

- Determinate installer (source + docs): https://github.com/DeterminateSystems/nix-installer
- Determinate install page: https://determinate.systems/
- Why a `/nix` volume on macOS: https://nixos.org/manual/nix/stable/installation/installing-binary
- Zero to Nix — install: https://zero-to-nix.com/start/install/
