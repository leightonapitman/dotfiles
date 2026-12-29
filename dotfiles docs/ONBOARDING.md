# Dotfiles: Project Onboarding Summary

> **Last updated:** 2026-11-29  
> **Entry point:** Read this file first for fast orientation. Follow the links at the bottom for full specifications.

---

## Project Summary

A personal, capability-based, cross-platform-ready dotfiles system built first for **macOS** (supporting both **personal** and **work/MDM** laptops) with future **Linux** and **Windows** expansion in mind. It pairs **`chezmoi`** (cross-platform templating and secret injection) with a custom **LuaJIT `dotfiles` CLI** (`status` / `doctor`) that manages machine profiles, verifies health, and troubleshoots OS-level drift and interference.

---

## Tech Stack

- **Deployment Engine:** `chezmoi` (`.chezmoiroot = home`)
- **Unifying Language:** Lua / LuaJIT (LazyVim Neovim, Rex, Hammerspoon, `shared/theme.lua` with Tokyo Night, `machine.lua`, `dotfiles` CLI)
- **Shell:** Hand-crafted Zsh (no Oh My Zsh, no Starship) + interlocking pill JJ-first prompt + `SHARE_HISTORY` + `fzf` (`Ctrl-R`) + native command-line syntax highlighting
- **VCS:** JJ (`jj`) colocated on top of Git
- **Secrets:** Bitwarden (`bw` CLI + SSH Agent) on personal; 1Password (`op` CLI + SSH Agent, `mode = "external"`) on work
- **macOS Adapters:** Rex (terminal/multiplexer), Hammerspoon 2 (`wm`, hotkeys, and menu bar timer in JS), Alfred 6 (thin `#` action launcher), Obsidian (Markdown vault notes & todos), MDHero (default standalone Markdown viewer via `mdh`), Kanata (cross-platform `keymap`), declarative macOS `defaults`
- **Packages / Runtimes:** Homebrew (`Brewfile.{core,personal,work}`) + `mise`

---

## Architecture Overview

```text
shared/theme.lua + home/ (chezmoi source) + scripts/ (~/.local/bin)
          |                      |
          v                      v
   machine.lua (profile) --> chezmoi + Bitwarden/1Password --> ~/ (Lua tools, Zsh, JJ, macOS adapters)
          |                                                           ^
          +--------------> cli/ (LuaJIT dotfiles CLI) ----------------+
                           status | doctor (--json, --fix)
                           (probes: packages, defaults drift, permissions, hotkeys, PATH, ssh-agent)
```

---

## Current Status

- **Completed:** Phases 0-3 (v1 macOS foundation, hand-crafted Zsh + JJ/Git + Bitwarden/1Password secrets, LazyVim + Rex + Hammerspoon + Kanata + Alfred/Obsidian workflows, declarative macOS defaults, and interference probes with `--fix`)
- **Next:** Ongoing personal tuning (e.g. `herdr`-style Rex keybindings) and future Phase 4+ (Linux/Windows adapters, interactive TUI, unit tests)

---

## Key Decisions (Do Not Revisit Without Strong Reason)

1. **Thin OS adapters, thick cross-platform core:** Keep logic in portable CLI tools/scripts (`~/.local/bin/note`, Neovim, JJ, Zsh); treat macOS GUI apps (Alfred, Hammerspoon, Rex) as thin adapters.
2. **Work/personal coexistence via profiles + ownership modes:** Untracked `machine.lua` selects `personal` vs `work`, disables disallowed capabilities, and marks company-managed tools `mode = "external"` (read-only). All configs use layered native includes (`conf.d/`, `local.d/`, `pcall(require, "local")`).
3. **No Starship / no Oh My Zsh:** Hand-crafted native Zsh prompt (JJ-first, Git fallback), native command highlighting, and explicit history hygiene (`SHARE_HISTORY` + `fzf` `Ctrl-R`) so we own every decision.
4. **Rex replaces `tmux` on macOS:** Rex provides persistent client-server multiplexing + Lua config + scriptable CLI.
5. **LazyVim over barebones Neovim:** Coming from LazyVim, rebuilding LSP/completion/navigation from scratch added friction; LazyVim still consumes `shared/theme.lua` and `local.lua`.
6. **Declarative macOS defaults + structured `doctor` probes:** `adapters/macos/defaults.lua` drives both apply and drift detection; `dotfiles doctor` emits structured Lua tables / `--json` so a future TUI is just a renderer.

---

## Quick Start

- Preview changes: `dotfiles apply --dry-run` (or `chezmoi diff`)
- Apply configs: `dotfiles apply` (or `chezmoi apply`)
- Inspect state: `dotfiles status`
- Run diagnostics: `dotfiles doctor` (or `dotfiles doctor --json` / `dotfiles doctor --fix`)
- Inspect active theme: `dotfiles theme`

---

## Project Structure

```text
dotfiles/
├── dotfiles docs/ # Specifications (ONBOARDING, PRD, ARCHITECTURE, PLAN)
├── shared/        # Single source of truth Lua modules (theme.lua, capabilities.lua)
├── cli/           # Custom LuaJIT `dotfiles` CLI (bin/, lib/, probes/)
├── adapters/      # OS-specific manifests & defaults (adapters/macos/...)
├── scripts/       # Portable user workflow scripts (~/.local/bin/note, theme-export, apply-macos-defaults)
├── home/          # chezmoi source root (.chezmoiroot points here)
└── bootstrap.sh   # Minimal fresh-machine entry point
```

---

## Where to Find Details

- Product scope, requirements, open decisions -> `PRD.md`
- Diagrams, Lua schemas, full directory tree, CLI JSON contract, security & env vars -> `ARCHITECTURE.md`
- Phased build order, deliverables, exit criteria, time estimates -> `PLAN.md`
