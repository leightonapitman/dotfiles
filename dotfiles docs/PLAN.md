# Dotfiles - Implementation Plan

> **Version:** 1.0  
> **Last updated:** 2026-11-25  
> **Status:** Draft  
> **Current scope:** Phase 0-3 - macOS personal + work profiles, capability-based architecture, `chezmoi` deployment, shared Lua theme/style tokens, hand-crafted Zsh + JJ/Git + Neovim + Rex + Hammerspoon + Alfred/Obsidian workflows + 1Password (`op`) secrets, macOS system defaults, and Lua `dotfiles` CLI (`status` / `doctor`).  
> **This document describes WHAT needs to be built and in what order. See ARCHITECTURE.md for HOW.**

---

## Guiding Principle

Establish the profile/capability contract, `chezmoi` root, and `dotfiles doctor` skeleton first so every subsequent tool config is verifiable, non-destructive, and profile-safe from day one.

---

## Account Setup (Software Developer)

### Required Before Phase 0

- **1Password** - Personal (and/or work) account with **1Password CLI (`op`)** and **1Password SSH Agent** enabled. Required for secret templating and SSH/commit signing.
- **GitHub (or Git remote)** - Remote repository for syncing this dotfiles repo via `jj git push`.

### Required Before Phase 2

- **Alfred Powerpack** - Required for custom workflows on personal macOS (skipped on work machines where `launcher.mode = "disabled"`).
- **Obsidian** - Local vault directory configured in `machine.lua` (`obsidian_vault`).
- **Rex** - Installed on macOS for the `terminal` capability.

### Environment Variables

See `docs/ARCHITECTURE.md` §8 for the full environment variable table (`DOTFILES_DIR`, `DOTFILES_MACHINE_CONFIG`, `SSH_AUTH_SOCK`, `OBSIDIAN_VAULT`, `HISTFILE`, `FZF_DEFAULT_OPTS`, `XDG_CONFIG_HOME`, `XDG_STATE_HOME`).

---

## UI Design Approach

No external design mockups exist. Visual consistency across Neovim, Rex, Hammerspoon, Zsh prompt, `fzf`, and `delta` is governed strictly by the shared Lua design tokens in `shared/theme.lua` (`docs/ARCHITECTURE.md` §10).

---

## Phase 0: Foundation, Profiles & Deployment Skeleton

**Goal:** Stand up the repo layout, `chezmoi` root, `machine.lua` profile contract, shared Lua theme tokens, and minimal `dotfiles` CLI (`status` + `doctor` harness).

| # | Deliverable | Description | Dependencies |
|---|------------|-------------|--------------|
| 0.1 | Repo plumbing | `.chezmoiroot` (`home`), `.gitignore` (protecting `*.local`, `machine.lua`, secrets), `bootstrap.sh` | None |
| 0.2 | Capability & profile contract | `shared/capabilities.lua` + `home/dot_config/dotfiles/machine.lua.example` + `home/.chezmoi.toml.tmpl` + `home/.chezmoiignore.tmpl` | 0.1 |
| 0.3 | Shared theme module | `shared/theme.lua` + initial palette in `shared/themes/` + `scripts/theme-export` | 0.1 |
| 0.4 | `dotfiles` CLI skeleton | `cli/bin/dotfiles`, `cli/lib/{machine,runner,format,status,doctor}.lua`, `cli/probes/drift.lua` | 0.2 |
| 0.5 | Package manifests | `adapters/macos/Brewfile.{core,personal,work}` and `home/dot_config/mise/config.toml` | 0.2 |

**Exit criteria:**
- `chezmoi diff` executes cleanly with zero errors for both `profile = "personal"` and `profile = "work"`.
- `dotfiles status` and `dotfiles status --json` report JJ repo state, active profile, and resolved capabilities.
- `dotfiles doctor` and `dotfiles doctor --json` run and exit `0` on a configured profile, reporting disabled capabilities as `skipped`.

---

## Phase 1: Thick Cross-Platform Core (Shell, VCS, Secrets, Core CLI)

**Goal:** Deliver the daily-driver terminal core, hand-crafted Zsh, JJ + Git, 1Password integration, and modern CLI ergonomics, with full layered local overrides.

| # | Deliverable | Description | Dependencies |
|---|------------|-------------|--------------|
| 1.1 | Hand-crafted Zsh | `dot_zshrc.tmpl`, `10-history.zsh` (`SHARE_HISTORY`, dedup, `HIST_IGNORE_SPACE`), `20-prompt.zsh` (JJ-first, Git fallback), `30-fzf.zsh` (`Ctrl-R` themed from `theme.lua`), `40-aliases.zsh`, and `local.d/` loader | 0.3 |
| 1.2 | JJ + Git config | `jj/conf.d/{10-base,50-profile}.toml.tmpl` + minimal `dot_gitconfig.tmpl` with `[include]` / `[includeIf]` | 0.2 |
| 1.3 | 1Password (`op`) & SSH | SSH config with `Include ~/.ssh/config.d/*`, 1Password SSH agent socket wiring, and `op` template verification | 0.2, 1.2 |
| 1.4 | Core diagnostic probes | `cli/probes/{packages,shell,vcs,secrets}.lua` (PATH shadowing, `HISTFILE` writable, `op` auth, `SSH_AUTH_SOCK` verification) | 0.4, 1.1-1.3 |

**Exit criteria:**
- `hyperfine 'zsh -i -c exit'` measures < 150ms.
- Opening two terminal panes confirms `SHARE_HISTORY` and `Ctrl-R` fuzzy search via `fzf` with `theme.lua` colors.
- Prompt renders JJ change ID / bookmark inside a JJ repo and Git branch outside a JJ repo.
- Dropping a test file into `~/.config/zsh/local.d/` or `~/.config/jj/conf.d/99-local.toml` applies cleanly without `chezmoi diff` noise.
- `dotfiles doctor` passes all `shell`, `vcs`, `secrets`, and `packages` probes.

---

## Phase 2: Editor, Terminal, WM & Portable Workflows (macOS Adapters)

**Goal:** Complete the Lua-consistent interactive environment (Neovim, Rex, Hammerspoon), key remapping, and Alfred → Obsidian quick-capture workflows.

### Workstream A: Editor & Terminal (Lua Core)

| # | Deliverable | Description | Dependencies |
|---|------------|-------------|--------------|
| 2A.1 | Neovim config | Modular Lua config in `home/dot_config/nvim/` consuming `shared/theme.lua` + `pcall(require, "local")` | 0.3, 1.1 |
| 2A.2 | Rex config | Lua config in `home/dot_config/rex/` consuming `shared/theme.lua` + `pcall(require, "local")` | 0.3 |

### Workstream B: macOS Desktop Adapters & Workflows

| # | Deliverable | Description | Dependencies |
|---|------------|-------------|--------------|
| 2B.1 | Hammerspoon (`wm`) | `home/dot_hammerspoon/{init,wm,hotkeys}.lua` (window snapping/layouts, app hotkeys, `theme.lua`, `local.lua` hook) | 0.3 |
| 2B.2 | Key remapping (`keymap`) | Kanata cross-platform `.kbd` config (Caps Lock → Esc/Ctrl or Hyper key) + macOS launchd/permission wiring | 0.2 |
| 2B.3 | Portable workflows & Alfred | `scripts/note` (Markdown quick-capture to Obsidian Daily Note/Inbox) + thin Alfred workflow trigger in `adapters/macos/alfred/` | 0.2 |

**Exit criteria:**
- Editing `shared/theme.lua` + `chezmoi apply` visibly updates Neovim, Rex, Hammerspoon, Zsh prompt, and `fzf`.
- Running `~/.local/bin/note "test capture"` appends a timestamped entry to the configured Obsidian vault Markdown file; triggering via Alfred hotkey invokes the exact same script.
- Hammerspoon window management shortcuts and key remapping work reliably on macOS.
- Under `profile = "work"` with `launcher = "none"`, Alfred files are excluded by `.chezmoiignore.tmpl`.

---

## Phase 3: Declarative macOS System Defaults & Troubleshooting Probes

**Goal:** Add declarative OS preference management (`KeyRepeat`, `InitialKeyRepeat`, cursor/trackpad, Dock/Finder) and deep interference/troubleshooting probes in `dotfiles doctor`.

| # | Deliverable | Description | Dependencies |
|---|------------|-------------|--------------|
| 3.1 | Declarative macOS defaults | `adapters/macos/defaults.lua` + `run_onchange_after_macos-defaults.sh.tmpl` | 0.2 |
| 3.2 | System drift & interference probes | `cli/probes/{macos_defaults,macos_permissions,macos_hotkeys}.lua` (defaults drift, Accessibility/Input Monitoring permissions, Spotlight/Mission Control hotkey collisions) | 0.4, 2B.1, 3.1 |
| 3.3 | Safe `--fix` remediation | `dotfiles doctor --fix` executes `auto_fixable` commands (e.g., restoring drifted `KeyRepeat`), blocks mutations on `external` capabilities, and re-verifies | 3.2 |

**Exit criteria:**
- Manually altering `KeyRepeat` via `defaults write` is immediately flagged as `warn` by `dotfiles doctor` with expected vs actual values and root cause.
- Running `dotfiles doctor --fix` restores `KeyRepeat` and re-verifies `ok`.
- `dotfiles doctor` detects missing macOS Accessibility permissions or colliding Spotlight shortcuts with clear remediation hints.
- `dotfiles doctor --json` conforms to the schema in `docs/ARCHITECTURE.md` §5 and completes in < 2s.

---

## Future Phases (TODO)

- **Phase 4 - Cross-Platform Expansion:** Linux (`adapters/linux/`: Rex server/WezTerm, Rofi/Vicinae, Kanata, native packages) and Windows (`adapters/windows/`: WezTerm/WSL2, Flow Launcher, Kanata, `winget`/`scoop`).
- **Phase 5 - Interactive TUI:** Interactive terminal UI for `dotfiles status` and `dotfiles doctor` consuming the structured Lua/JSON engine, with filtering and one-key remediation.
- **Phase 6 - Automated Tests & CI:** Unit test suite for `cli/lib/` and `cli/probes/` with mocked command runners, plus Lua linting (`stylua`/`luacheck`).

---

## Dependency Graph

```text
Phase 0 (Foundation, Profiles, Theme, CLI Skeleton)
  └── Phase 1 (Zsh, JJ/Git, 1Password, Core Probes)
        ├── Phase 2A (Neovim + Rex)
        ├── Phase 2B (Hammerspoon, Keymap, Alfred → Obsidian)
        └── Phase 3 (macOS Defaults + Interference Probes + --fix)

Phase 4+ (Linux/Windows Adapters, TUI, CI) - TODO
```

**Critical path:** Phase 0 → Phase 1 → Phase 3 (Phase 2A and 2B run in parallel once Phase 1 is complete).

---

## Corrections and Decisions

| # | What We Tried | Why It Was Wrong | What We Do Instead | Why Not To Revisit |
|---|--------------|------------------|--------------------|--------------------|
| 1 | Building tool configs before the profile & `doctor` skeleton | Leads to hardcoded personal assumptions that have to be untangled when adding a work profile or drift checks | Build Phase 0 (profiles, `.chezmoiignore`, CLI harness) first | Retrofitting `managed`/`external` ownership and profile gating onto already-written configs causes churn and missed exclusions. |

---

## Time Estimates

| Phase | Estimated Effort | Notes |
|-------|-----------------|-------|
| Phase 0 | 2-3 hours | Repo plumbing, `chezmoi` root, `machine.lua`, `theme.lua`, CLI skeleton |
| Phase 1 | 3-4 hours | Hand-crafted Zsh + JJ prompt, `fzf` history, JJ/Git layered configs, `op` wiring, core probes |
| Phase 2 | 4-6 hours | Neovim, Rex, Hammerspoon `wm`, keymap, `note` script + Alfred trigger |
| Phase 3 | 2-3 hours | Declarative `defaults.lua`, macOS interference probes, `--fix` flow |
| **Total (v1 macOS)** | **~11-16 hours** | Single developer, incremental slices |

---

*[End of PLAN.md]*
