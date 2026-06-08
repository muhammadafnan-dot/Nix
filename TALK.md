# Tech Talk — "git clone for your laptop": Reproducible environments with Nix

**Format:** ~30 min + Q&A · slides + live demo
**Angle:** lose your laptop → clone a repo → one command → identical machine. Everything is just *applying one idea* at bigger scopes.
**Audience:** full-stack engineers (JS/TS/Python). Lean on analogies they already own (`package-lock.json`, `nvm`, Docker).

> Speaker rule: every claim gets a live proof or a concrete number. No abstract "reproducibility" slides without a demo behind them.

---

## Arc (timings)

| # | Section | ~min | Mode |
|---|---|---|---|
| 1 | Hook: the lost laptop | 2 | slide |
| 2 | The problem (you already live this) | 3 | slide + their pain |
| 3 | The one idea: derivations + the store | 4 | slide |
| 4 | "Nix" is 5 things | 2 | slide |
| 5 | **Demo 1**: dev shell — isolation, pinning, EOL block | 6 | live |
| 6 | Scaling the idea: home-manager → nix-darwin | 4 | slide |
| 7 | **Demo 2**: `rebuild` — one command, whole machine | 4 | live |
| 8 | The honest tradeoffs | 3 | slide |
| 9 | How far it goes + what we should adopt | 2 | slide |
| — | Q&A | — | — |

---

## 1. Hook (2 min)

> "Your laptop dies tomorrow. How long until you're productive again? A day? Two? How much of your setup is in your head, or in a bash script you haven't run in a year?"

Tease the ending: *"By the end I'll rebuild my entire Mac — tools, apps, macOS settings — from a git repo, with one command. Let me show you the idea that makes that possible."*

## 2. The problem — you already live this (3 min)

Every package manager mutates **global state**:
- `brew install`, `npm i -g`, `pip install`, `nvm use` → all write to shared global locations.

Three consequences:
1. **Conflicts** — two projects, two node versions, one global slot.
2. **Drift** — "works on my machine" is *literally* because your globals ≠ mine.
3. **No real reproducibility** — `package-lock.json` pins your npm deps, but not node, OpenSSL, or the compiler underneath.

**Show my actual `brew leaves`** (the "before" slide — this lands because it's real):
```
nvm  mise  go  php  ruby  python@3.10  python@3.11  python@3.13
mysql  postgresql@14  redis  azure-cli  terraform  ...
```
> "This is my machine. Unpinned, unversioned, different from yours, invisible to git. Nobody could reproduce it. This is the disease."

## 3. The one idea (4 min) — the heart of the talk

**A derivation is a pure function: `inputs → output`.** Inputs = *every* dependency pinned by hash (compiler, libs, flags, all the way down). Output goes to `/nix/store/<hash>-name/`.

- Same inputs → same hash → same bytes. Any machine, any year.
- Different versions → different hashes → **coexist**. No shared slot to fight over → conflicts become *impossible*, not "managed."
- Nothing global. Your "environment" is just symlinks into the store. Tear it down → store untouched → no drift.

Analogy slide:
| Your world | Nix |
|---|---|
| `package-lock.json` | `flake.lock`, but for the *entire* toolchain |
| `nvm`/`pyenv` | one mechanism, versions can't collide |
| `Dockerfile` (for repro) | derivations — cached, composable, no layers |

**One-liner to repeat:** *"Nix makes building software a pure function of its fully-pinned inputs — same description, same result, forever."*

## 4. "Nix" is 5 things (2 min)

Clears the #1 confusion up front:
1. **Language** — tiny, pure, lazy; only describes builds/configs.
2. **Package manager** — the `nix` CLI + `/nix/store`.
3. **Nixpkgs** — ~100k packages + stdlib.
4. **NixOS** — a Linux distro that's one derivation (Linux only).
5. **Flakes** — pin inputs + declare outputs (`flake.lock`).

> "Today: package manager + flakes + a bit of language. That's enough to change how your team works."

---

## 5. DEMO 1 — dev shell (6 min) — see live-demo script at the bottom

Beats to hit, in order:
1. `cat flake.nix` — "8 lines. node + python, pinned."
2. `nix develop` → `node --version` (v22), `which node` → **`/nix/store/...`, not nvm, not /usr/local**. *The isolation reveal.*
3. `exit`; `which node` → back to nvm's node 18, **untouched**. "No global mutation. It cleaned up itself."
4. The EOL beat: show `nodejs_20` → `error: refusing ... end of life`. *"Nix knows my toolchain's security status and blocks EOL by default. Try that with Homebrew."*
5. `cat flake.lock` — "this one pinned commit is why my teammate gets byte-identical tools. This is `package-lock.json` for the whole stack."

Payoff line: *"One file in the repo. Every dev, every CI run — identical. The 'works on my machine' Slack thread is dead."*

## 6. Scaling the idea (4 min)

Same derivation idea, bigger scopes:
- **home-manager** — your *user*: dotfiles, git config, CLI tools, as code. Every change is a **generation** → atomic rollback. (Show: `home-manager generations`.)
- **nix-darwin** — the *machine*: macOS defaults (key repeat, dock), system packages, **GUI apps via Homebrew casks** — declaratively.

Slide: the three layers stack → Nix (engine) · home-manager (user) · nix-darwin (system).

## 7. DEMO 2 — the lost laptop (4 min)

1. `cat darwin.nix` — point at `system.defaults` (dock, key repeat) and `homebrew.casks = [ "iterm2" "visual-studio-code" ]`. *"My apps and OS settings are in git."*
2. `rebuild` → narrate the one command doing system + casks + home-manager together. `Using iterm2` / `Using visual-studio-code`.
3. Open `BOOTSTRAP.md` — the fresh-Mac runbook. *"New laptop: install Nix, install brew, clone, one command. ~30 minutes to my exact setup."*
4. **Honesty beat** (builds trust): *"It restores my **environment**, not my **data**. Secrets and app state still come from backups — and that's the right boundary."*

Payoff line: *"My machine is now code. Reviewable, version-controlled, reproducible, and I can roll back any change."*

## 8. The honest tradeoffs (3 min) — don't skip; this earns credibility

- **Learning curve is real** — the language is unusual; error messages are rough (show the `homeDirectory ... is not of type 'absolute path'` one — "this is a *good* day").
- **Docs are fragmented** — official vs wiki vs flakes-vs-classic. Googling gives contradictory answers.
- **Two paradigms** coexist (`nix-shell` classic vs flakes) — pick flakes, ignore the rest.
- **macOS specifics** — Determinate vs nix-darwin both want to own Nix (`nix.enable = false` handshake); `sudo` strips PATH; etc.
- **It's not magic** — doesn't restore data/secrets; brew casks aren't perfectly pinned like nixpkgs.

> "I'm not selling utopia. I'm saying the core idea is worth the climb — and you can adopt the easy 80% (dev shells) without the hard 20% (managing your whole OS)."

## 9. How far it goes + the ask (2 min)

Ladder of ambition:
1. **Dev shells** ← start here, team-wide. Highest value/effort.
2. **Reproducible CI** — same shell locally and in GitHub Actions.
3. **Nix-built Docker images** — smaller, reproducible, no daemon.
4. **Whole-machine** (home-manager + nix-darwin) — what I demoed.
5. **NixOS fleets** — entire servers/fleets as code, atomic rollback.

**The ask:** *"Let's pilot dev shells on one repo next sprint. One `flake.nix`, and onboarding + CI stop drifting. I'll pair with anyone who wants in."*

---

## Anticipated Q&A (rehearse these)

- **"Isn't this just Docker?"** Docker isolates at *runtime* with layers; Nix pins at *build* time, content-addressed, no daemon, and composes. You can even build Docker images *with* Nix. They're complementary — Nix for the toolchain, containers for deployment.
- **"Disk space?"** The store grows; `nix-collect-garbage -d` reclaims it. Old generations are the cost of free rollback — you choose how many to keep.
- **"Onboarding cost for the team?"** Devs only learn `nix develop` (or just `cd` with direnv). Authoring flakes is one or two people. Consumption ≠ authorship.
- **"Does it lock us in?"** Dev shells are additive and removable — delete `flake.nix`, nothing left behind. Low commitment to try.
- **"Apple Silicon / M-series fine?"** Yes — `aarch64-darwin` is first-class. Demoed on it.
- **"Secrets?"** Not in the repo. `sops-nix`/`agenix` for encrypted secrets, or a password manager. Nix does environment, not data.
- **"Why not just a setup.sh?"** A script *does* steps and drifts; Nix *describes* the end state and converges — delete a line, the thing is actually gone. And it's pinned + rollback-able.

---

## LIVE-DEMO SCRIPT (exact commands — pre-run once to warm the cache!)

> Pre-flight (the night before): run every command once so downloads are cached and the demo is instant. Have a terminal with a big font. Keep `darwin.nix`/`home.nix` open in the editor.

### Demo 1 — dev shell
```bash
cd ~/workspace/nix/demos/devshell
bat flake.nix                      # show the 8 lines
nix develop                        # enter
node --version                     # v22
which node                         # /nix/store/...  ← THE reveal
jq --version                       # 1.8.1 (nix)
exit
which node                         # nvm node 18 — untouched
jq --version                       # 1.7.1-apple — system, untouched
# EOL beat: temporarily set nodejs_20 in flake.nix, then:
nix develop                        # → "refusing ... end of life" error
cat flake.lock                     # the single pinned commit
```

### Demo 2 — whole machine
```bash
cd ~/workspace/nix/config
bat darwin.nix                     # show system.defaults + homebrew.casks
rebuild                            # one command: system + casks + home-manager
home-manager generations           # rollback points (or: darwin-rebuild --list-generations)
bat BOOTSTRAP.md                   # the fresh-Mac runbook
```

### Fallbacks
- If wifi dies: everything is cached from pre-flight → still works offline.
- If a switch errors live: *"This is the real experience — let's read the error together,"* then roll back to a known generation. Turns a failure into a credibility moment.

---

## Slide checklist
- [ ] `brew leaves` "before" slide (real, yours)
- [ ] derivation diagram: inputs → hash → /nix/store
- [ ] analogy table (package-lock/nvm/Docker → Nix)
- [ ] 5-things slide
- [ ] three-layers stack diagram
- [ ] restores-vs-doesn't table
- [ ] tradeoffs slide (the trust-builder)
- [ ] the ask (pilot dev shells)
```
