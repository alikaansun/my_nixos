# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Personal NixOS / nix-darwin dotfiles using a flake-parts + import-tree architecture. All `.nix` files under `modules/` are automatically discovered and merged via `import-tree` — no manual registration is needed when adding new modules.

Keep everything inside the Nix / home-manager declarative model. Do **not** introduce off-nix workarounds (hand-written plugin/script files dropped on disk, imperative config edits, tools managed outside the flake). Reach for upstream/home-manager options and proper pinned inputs (e.g. yazi plugins pinned in `.tack/pins.toml` like `yazi-lazygit`) instead.

## Key Commands

Apply configuration on NixOS:
```bash
nixos-rebuild switch --sudo --flake ~/.dotfiles#$(hostname)
# or via alias:
nrs
```

Apply configuration on macOS (leona):
```bash
ulimit -n 10240 && sudo darwin-rebuild switch --flake ~/.dotfiles#$(hostname)
# or via alias:
drs
```

Update all inputs (tack pins):
```bash
cd ~/.dotfiles && GH_TOKEN=$(gh auth token) tack update
# or via alias:
nixupp
```

Add / remove an input: `tack add <name> <url>` (`--fetch` for non-flake) / `tack rm <name>`; preview updates with `tack look`.

Format Nix files:
```bash
nix fmt
```

Garbage collect (keep last 3 generations):
```bash
sudo nix-env -p /nix/var/nix/profiles/system --delete-generations +3 && sudo nix-collect-garbage
# or via alias:
ngc
```

Capture current KDE Plasma settings as Nix:
```bash
nix run github:nix-community/plasma-manager > ~/.dotfiles/modules/home/plasma.txt
# or via alias:
rc2nix
```

## Architecture

### Repository Layout

```
.
├── flake.nix                          # flake-parts entry; feeds import-tree ./modules
├── .tack/                             # tack pins: the flake has no `inputs`
│   ├── pins.toml                      # input declarations (url, follows, type = "fetch")
│   ├── pins.lock.json                 # written by `tack update`
│   └── default.nix                    # tack-managed resolver (`import ./.tack`)
├── .sops.yaml                         # age-key → secret-path access rules
├── README.md
└── modules/
    ├── common.nix                     # shared NixOS base (sops, pipewire, user, locale)
    ├── gaming.nix
    ├── gc.nix                         # weekly garbage collection
    ├── hypr.nix
    ├── kde.nix
    ├── stylix.nix                     # system-wide theming (Gruvbox Dark, Fira Code)
    ├── vars.nix                       # shared variables → flake.vars
    ├── virtualisation.nix
    ├── _files/
    │   ├── hypr/
    │   │   ├── hyprland.lua           # Hyprland Lua config; loads optional per-host host.lua
    │   │   ├── kanagawa-wave.json     # Noctalia palette: Kanagawa with blue accent instead of green
    │   │   ├── noctalia.toml          # Noctalia shell settings
    │   │   ├── scripts.nix            # hypr-desktop-menu / keybind-help / record-toggle
    │   │   └── test-runner.nix        # `nix run .#hyprland-test`: nested Hyprland window on KDE
    │   ├── jupynvim/default.nix       # package expr for the jupynvim plugin (upstreamed to nixpkgs)
    │   ├── pythonEnv.nix              # reusable Python env exposed as a flake package
    │   └── zotero_sync.py             # Zotero PDFs → markdown + Obsidian library index
    ├── desktop/
    │   ├── fav.jpg
    │   ├── fav1.jpg
    │   └── fav2.jpeg
    ├── home/                          # Home Manager modules
    │   ├── common.nix
    │   ├── git.nix
    │   ├── herdr.nix
    │   ├── hyprland.nix
    │   ├── nvim.nix
    │   ├── obs.nix                    # Obsidian + obsidian-cli, vault from vars.obsidian
    │   ├── plasma.nix
    │   ├── plasma.txt                 # plasma-manager capture output
    │   ├── ssh.nix                    # sops ssh config, pinned known_hosts, herdr machine catalog
    │   ├── sym.nix                    # hand-managed symlinks (~/.claude → vault/_drasleona)
    │   ├── terminal.nix
    │   ├── wow.nix                    # World of Warcraft via nix-warcraft (addons)
    │   ├── yazi.nix
    │   ├── zed.nix
    │   └── zotero.nix                 # zotero-md-sync package + rebuild activation hook
    ├── hosts/
    │   ├── arondil/                   # NixOS x86_64, AMD GPU (KDE Plasma)
    │   │   ├── configuration.nix
    │   │   └── _files/{hardware-configuration.nix, home.nix}
    │   ├── eldunari/                  # NixOS x86_64, WSL2
    │   │   ├── configuration.nix
    │   │   └── _files/home.nix
    │   └── leona/                     # macOS aarch64 (nix-darwin)
    │       ├── configuration.nix
    │       └── _files/home.nix
    ├── secrets/
    │   └── secrets.yaml               # sops-encrypted secrets
    └── services/                      # opt-in service modules
        ├── audiobookshelf.nix
        ├── caddy.nix
        ├── hermes.nix
        ├── kanata.nix
        ├── kiwix.nix                  # kiwix-serve offline ZIM library (/srv/kiwix) behind caddy
        ├── localai.nix
        ├── miniflux.nix
        ├── navidrome.nix
        ├── nextcloud.nix
        ├── paperless.nix
        ├── rustdeskServer.nix
        ├── tailscale.nix
        └── darwin/                    # macOS-only services
            ├── aerospace.nix
            ├── homebrew.nix
            └── sketchy.nix
```

### Inputs (tack)

Inputs are [tack](https://github.com/manic-systems/tack) pins, not flake inputs. `flake.nix` passes `import ./.tack` to flake-parts as `inputs` and as `self.inputs` (flake-parts builds `inputs'` from the latter). Modules still use `inputs.<name>` as before. New `.tack` files must be `git add`ed before a rebuild sees them.

### Module Auto-Discovery

`flake.nix` passes `import-tree ./modules` to flake-parts. Every `.nix` file under `modules/` is automatically imported and merged. Modules export their configuration under `flake.nixosModules.<name>`, `flake.homeModules.<name>`, or `flake.darwinModules.<name>`.

### Hosts

| Host | Platform | Role |
|------|----------|------|
| `arondil` | NixOS x86_64, AMD GPU | Desktop (KDE Plasma) |
| `eldunari` | NixOS x86_64, WSL2 | Windows Subsystem for Linux |
| `leona` | macOS aarch64 (nix-darwin) | MacBook |

Each host lives in `modules/hosts/<name>/configuration.nix` and imports the modules it needs explicitly. Home Manager config lives in `modules/hosts/<name>/_files/home.nix`.

### Module Layout

- `modules/common.nix` — shared NixOS base (sops, pipewire, user `alik`, locale)
- `modules/home/` — Home Manager modules (terminal, nvim, git, KDE plasma, hyprland, zed, yazi)
- `modules/services/` — opt-in service modules (caddy, nextcloud, miniflux, audiobookshelf, paperless, tailscale, hermes-agent, kanata, kiwix, rustdeskServer)
- `modules/services/darwin/` — macOS-only services (aerospace, homebrew, sketchy)
- `modules/vars.nix` — shared variables (hostnames, IPs, ports) exported as `flake.vars` and passed via `specialArgs`
- `modules/stylix.nix` — system-wide theming (Gruvbox Dark, Fira Code)
- `modules/gc.nix` — automatic weekly garbage collection
- `modules/_files/pythonEnv.nix` — reusable Python environment exposed as a flake package
- `modules/_files/hypr/` — Hyprland + Noctalia config files; `nix run .#hyprland-test` runs them live from `~/.dotfiles` in a nested window with isolated `XDG_*` dirs and a `systemctl` stub (never start nested Hyprland on KDE without it)
- `modules/home/sym.nix` — hand-managed symlinks; assistant config lives in the vault under `_drasleona` and is linked into `~/.claude`
- `modules/home/zotero.nix` — installs `zotero-md-sync` and runs it on every rebuild; converts Zotero PDFs to markdown and indexes the library into the vault

### Secrets (sops-nix)

Secrets are encrypted in `modules/secrets/secrets.yaml` using age keys for three hosts (desktop/laptop/leona). Key file on each machine: `~/.config/sops/age/keys.txt`. The `.sops.yaml` at the repo root defines which age keys can decrypt which paths.

### Shared Variables Pattern

Service modules receive `vars` via `specialArgs` (set in each host's configuration):
```nix
specialArgs = { inherit inputs self; vars = self.vars; };
```
Use `vars.serviceName.port`, `vars.serviceName.hostName`, etc. rather than hardcoding values.

### Cross-Platform Conditionals

Home Manager modules use `pkgs.stdenv.isLinux` / `pkgs.stdenv.isDarwin` for platform-specific packages and settings. See `modules/home/terminal.nix` for examples.
