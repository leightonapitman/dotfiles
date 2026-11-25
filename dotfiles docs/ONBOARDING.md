# Dotfiles — Project Onboarding Summary

> **Last updated:** 2026-11-25  
> **Entry point:** Read this file first for fast orientation. Follow the links at the bottom for full specifications.

---

## Project Summary

A personal, capability-based, cross-platform-ready dotfiles system built first for **macOS** (supporting both **personal** and **work/MDM** laptops) with future **Linux** and **Windows** expansion in mind. It pairs **`chezmoi`** (cross-platform templating + 1Password secret injection) with a custom **Lua `dotfiles` CLI** (`status` / `doctor`) that manages machine profiles, verifies health, and troubleshoots OS-level drift and interference.

---

## Tech Stack

- **Deployment Engine:** `chezmoi` (`.chezmoiroot = home`)
- **Unifying Language:** Lua / LuaJIT (Neovim minimal modular Lua, Rex, Hammerspoon, `shared/theme.lua` w/ Tokyo Night, `machine.lua`, `dotfiles` CLI)
- **Shell:** Hand-crafted Zsh (no Oh My Zsh, no Starship) + custom JJ-first prompt + `SHARE_HISTORY` + `fzf` (`Ctrl-R`)
- **VCS:** JJ (`jj`) colocated on top of Git
- **Secrets:** 1Password CLI (`op`) + 1Password SSH Agent
- **macOS Adapters:** Rex (terminal/multiplexer), Hammerspoon (`wm` + hotkeys), Alfred (thin launcher), Obsidian (Markdown notes), Kanata (cross-platform `keymap`), declarative macOS `defaults`
- **Packages / Runtimes:** Homebrew (`Brewfile.{core,personal,work}`) + `mise`

---

## Architecture Overview

```text
shared/theme.lua + home/ (chezmoi source) + scripts/ (~/.local/bin)
          │                      │
          ▼                      ▼
   machine.lua (profile) ──► chezmoi + 1Password (op) ──► ~/ (Lua tools, Zsh, JJ, macOS adapters)
          │                                                       ▲
          └──────────────► cli/ (Lua dotfiles CLI) ───────────────┘
                           status | doctor (--json, --fix)
                           (probes: packages, defaults drift, permissions, hotkeys, PATH, ssh-agent)
```

---

## Current Status

- **Completed:** Initial planning specs (`PRD.md`, `ARCHITECTURE.md`, `PLAN.md`, `ONBOARDING.md`) with all architectural decisions locked in
- **Next:** **Phase 0** — Repo plumbing, `chezmoi` root, `machine.lua` contract, `shared/theme.lua` (Tokyo Night), and LuaJIT `dotfiles` CLI skeleton

---

## Key Decisions (Do Not Revisit Without Strong Reason)

1. **Thin OS adapters, thick cross-platform core:** Keep logic in portable CLI tools/scripts (`~/.local/bin/note`, Neovim, JJ, Zsh); treat macOS GUI apps (Alfred, Hammerspoon, Rex) as thin adapters.
2. **Work/personal coexistence via profiles + ownership modes:** Untracked `machine.lua` selects `personal` vs `work`, disables disallowed capabilities, and marks company-managed tools `mode = "external"` (read-only). All configs use layered native includes (`conf.d/`, `local.d/`, `pcall(require, "local")`).
3. **No Starship / no Oh My Zsh:** Hand-crafted native Zsh prompt (JJ-first, Git fallback) and explicit history hygiene (`SHARE_HISTORY` + `fzf` `Ctrl-R`) so we own every decision.
4. **Rex replaces `tmux` on macOS:** Rex provides persistent client-server multiplexing + Lua config + scriptable CLI.
5. **Declarative macOS defaults + structured `doctor` probes:** `adapters/macos/defaults.lua` drives both apply and drift detection; `dotfiles doctor` emits structured Lua tables / `--json` so a future TUI is just a renderer.

---

## Quick Start

*(Available after Phase 0 implementation)*
- Preview changes: `chezmoi diff`
- Apply configs: `dotfiles apply` (or `chezmoi apply`)
- Inspect state: `dotfiles status`
- Run diagnostics: `dotfiles doctor` (or `dotfiles doctor --json` / `dotfiles doctor --fix`)

---

## Project Structure

```text
dotfiles/
├── docs/          # Specifications (ONBOARDING, PRD, ARCHITECTURE, PLAN)
├── shared/        # Single source of truth Lua modules (theme.lua, capabilities.lua)
├── cli/           # Custom Lua `dotfiles` CLI (bin/, lib/, probes/)
├── adapters/      # OS-specific manifests & defaults (adapters/macos/...)
├── scripts/       # Portable user workflow scripts (~/.local/bin/note, etc.)
├── home/          # chezmoi source root (.chezmoiroot points here)
└── bootstrap.sh   # Minimal fresh-machine entry point
```

---

## Where to Find Details

- Product scope, requirements, open decisions → `docs/PRD.md`
- Diagrams, Lua schemas, full directory tree, CLI JSON contract, security & env vars → `docs/ARCHITECTURE.md`
- Phased build order, deliverables, exit criteria, time estimates → `docs/PLAN.md`
