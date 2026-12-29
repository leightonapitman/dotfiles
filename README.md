# dotfiles

My personal, capability-based developer environment configs built for macOS (supporting both **personal** and **work** machines) with future Linux and Windows adapters in mind.

## Design Principles

- **Thin OS adapters, with a cross-platform core:** Portable configs and workflow scripts live at the center. OS-native apps sit on the edge as thin adapters.
- **Personal and work coexistence:** An untracked `~/.config/dotfiles/machine.lua` selects a `personal` or `work` profile and sets per-capability ownership. Tools use native layered includes so corporate or MDM-managed configs stay intact.
- **Single source of truth for themes:** Shared Lua design tokens in `shared/themes/` drive Zsh prompt and syntax highlighting, `fzf`, LazyVim, Hammerspoon, and Rex theme exports from one setting.

## Stack

| Capability | Tool | Notes |
| :--- | :--- | :--- |
| **Deployment** | `chezmoi` + LuaJIT `dotfiles` CLI | `.chezmoiroot` points at `home/`; CLI adds `status`, `doctor`, and `--fix` |
| **Terminal / Mux** | Rex | Lua config (`~/.config/rex/init.lua`) with `Ctrl+b` bindings |
| **Editor** | Neovim (LazyVim) | Synced to `shared/theme.lua` + optional untracked `local.lua` |
| **Shell** | `SHARE_HISTORY`, `fzf` `Ctrl-R`, native command highlighting |
| **Secrets** | Bitwarden (`personal`) / 1Password (`work`) | Swappable `secrets` capability with SSH agent wiring |
| **Window Manager** | Hammerspoon 2 | JavaScript (`~/.config/Hammerspoon2/`) window snapping, hotkeys, and menu bar timer |
| **Keymap** | Kanata | Cross-platform `.kbd` (Caps Lock: tap for `Esc`, hold for `LCtrl`) |
| **Notes & Launcher** | Obsidian + Alfred 6 | Portable `~/.local/bin/{note,todo,timer,obs}` CLIs; Alfred `#` actions act as thin triggers |
| **Markdown Viewer** | MDHero | Default standalone macOS `.md` viewer (`mdh <file.md>`) with Quick Look support |
| **Packages / Runtimes** | Homebrew + `mise` | Split `Brewfile.{core,personal,work}` and global `mise` tools |
| **System Defaults** | Declarative `defaults.lua` | Applies macOS key repeat, press-and-hold, trackpad, Finder, and Dock settings and detects drift |

## Quick Start

### Personal Mac

```zsh
git clone <repo-url> ~/Dev/Projects/dotfiles
cd ~/Dev/Projects/dotfiles
./bootstrap.sh
```

`bootstrap.sh` installs Homebrew, `chezmoi`, and `luajit` if missing, creates `~/.config/dotfiles/machine.lua` from the example template, links `~/.local/bin/{dotfiles,theme-export,note}`, and runs `chezmoi init`.

Preview and apply:

```zsh
chezmoi diff
dotfiles apply
exec zsh
dotfiles doctor
```

Install core and personal Homebrew packages (optional):

```zsh
brew bundle --file=~/Dev/Projects/dotfiles/adapters/macos/Brewfile.core
brew bundle --file=~/Dev/Projects/dotfiles/adapters/macos/Brewfile.personal
```

### Work Mac

Run `./bootstrap.sh` and choose `work` when prompted (disables Alfred and switches `secrets` to `1password` with `mode = "external"`). Then update `~/.config/dotfiles/machine.lua` to `profile = "work"` and set `mode = "disabled"` for any capability not allowed on your work machine.

Before applying, run `chezmoi diff` and move any existing company-specific config into untracked local override hooks:

- Zsh hooks / PATHs / proxies: `~/.config/zsh/local.d/work.zsh` or `~/.zshrc.local`
- Git identity / corporate hosts: `~/.gitconfig.local` or `~/.gitconfig.work`
- JJ identity / signing: `~/.config/jj/conf.d/99-local.toml`
- SSH hosts: `~/.ssh/config.d/work`
- Lua tool tweaks: `local.lua` in Neovim or Hammerspoon

Then apply and verify:

```zsh
dotfiles apply
exec zsh
dotfiles status
dotfiles doctor
```

## Daily Commands

| Command | What It Does |
| :--- | :--- |
| `dotfiles status` | Shows JJ repo state, active profile, resolved capabilities, and `chezmoi` drift (`--json` supported) |
| `dotfiles doctor` | Runs health and interference probes: packages, PATH shadowing, Zsh history, JJ/Git, SSH agent, macOS defaults drift, app permissions, Spotlight hotkey collisions |
| `dotfiles doctor --fix` | Runs safe auto-remediations (skipping `external` capabilities) and re-verifies |
| `dotfiles doctor --cap <name>` | Runs probes for a single capability (e.g. `system`, `secrets`, `shell`) |
| `dotfiles apply [--dry-run]` | Wraps `chezmoi apply` / `chezmoi diff` |
| `dotfiles theme [name]` | Inspects the active or named theme from `shared/themes/` |
| `theme-export [zsh\|fzf\|ghostty\|json]` | Exports active theme tokens for non-Lua tools (use `ghostty` to import into Rex) |
| `note "text"` / `note --inbox "text"` / `note --open` | Appends timestamped Markdown bullets to your Obsidian vault |
| `todo [list\|add\|done\|open]` | Manages Obsidian `Todos.md` checkboxes (also wired to Alfred `#todo`) |
| `timer <15\|1.5\|15:30\|5:30:30> [label]` | Starts a countdown timer in Hammerspoon 2 menu bar (also wired to Alfred `#timer`) |
| `obs [vault-file.md]` | Opens a vault Markdown file in Obsidian |
| `mdh [file.md...]` | Opens any Markdown file in MDHero (default standalone `.md` viewer) |

## Keybindings Quick Reference

- **Kanata:** `Caps Lock` tap -> `Escape`, hold -> `Left Control`
- **Rex (`Ctrl+b` prefix):** `v` split right, `-` split down, `h/j/k/l` focus pane, `x` close pane, `z` zoom, `c` new tab, `Shift+x` close tab, `n`/`p`/`1..9` switch tabs, `w` switch session, `Ctrl+b Ctrl+b` literal `Ctrl+b`
- **Hammerspoon (`Ctrl+Alt+Cmd` chord):** `h/j/k/l` window halves, `m` maximize, `c` center, `n` next monitor, `t` focus Rex, `o` focus Obsidian, `Space` quick note, `r` reload config

## Repository Layout

```text
dotfiles/
├── adapters/macos/    # Declarative macOS defaults.lua, Brewfiles, thin Alfred wrapper
├── cli/               # LuaJIT `dotfiles` CLI (bin/, lib/, probes/)
├── dotfiles docs/     # Project specs (ONBOARDING, PRD, ARCHITECTURE, PLAN)
├── home/              # chezmoi source root (.chezmoiroot points here)
├── scripts/           # Portable executables (note, theme-export, apply-macos-defaults)
├── shared/            # Single source of truth Lua modules (capabilities.lua, theme.lua, themes/)
└── bootstrap.sh       # Minimal fresh-macOS bootstrap entry point
```

See [dotfiles docs/ONBOARDING.md](dotfiles%20docs/ONBOARDING.md) for architecture details and the roadmap (cross-platform Linux/Windows adapters, interactive TUI, and CI tests).
