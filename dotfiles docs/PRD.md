# Dotfiles - Product Requirements Document

> **Version:** 1.0  
> **Last updated:** 2026-11-25  
> **Status:** Draft  
> **Current scope:** Phase 0-3 - macOS personal + work profiles, capability-based architecture, `chezmoi` deployment, shared Lua theme/style tokens, hand-crafted Zsh + JJ/Git + Neovim + Rex + Hammerspoon + Alfred/Obsidian workflows + 1Password (`op`) secrets, macOS system defaults, and Lua `dotfiles` CLI (`status` / `doctor`).

---

## 1. Product Overview

### 1.1 What Is Dotfiles?

A personal, opinionated, cross-platform-ready developer environment configuration and management system. It starts on macOS while keeping a strict separation between a **thick cross-platform core** (Neovim, JJ/Git, Zsh, CLI toolkit, portable workflow scripts, shared Lua styling) and **thin OS-specific adapters** (Rex, Hammerspoon, Alfred, Karabiner/Kanata, macOS `defaults`). It uses `chezmoi` for rendering, templating, and secret injection, fronted by a custom Lua `dotfiles` CLI that provides machine profile awareness, health diagnostics, and system-interference troubleshooting.

### 1.2 What Dotfiles Is NOT

- Not a monolithic, macOS-only shell script dump that blindly overwrites files on a machine.
- Not a wrapper around heavy, opaque shell frameworks (no Oh My Zsh, no Starship).
- Not a secret store - zero plaintext credentials, API keys, or private SSH keys are ever committed to version control.
- Not a replacement for enterprise MDM or company-managed software - it must coexist cleanly with corporate tooling and policies.

### 1.3 Target Users

| Persona | Description | Primary Need |
|---------|-------------|--------------|
| **Owner - Personal macOS** | Primary daily-driver Mac for personal engineering and writing | Full capability stack (Rex, Neovim, Obsidian, Alfred, Hammerspoon, 1Password, custom macOS defaults) with fast, reproducible bootstrap and zero config drift |
| **Owner - Work macOS** | Company-issued Mac with MDM, corporate Git/SSH/Zsh hooks, and potential restrictions on disallowed tools | Selective capability enablement (`work` profile), `external` ownership mode for company-managed tools, and non-destructive layered includes |
| **Owner - Future Linux / Windows** | Future secondary machines or remote dev hosts (Linux / WSL2 / native Windows) | Reuse of core configs, scripts, Lua theme, and `dotfiles` CLI conventions by adding OS adapters without rewriting core workflows |

### 1.4 Competitive Positioning

Most public dotfiles repos either rely on brittle symlink scripts (breaking on Windows or work machines) or adopt heavy opinionated meta-tools (Starship, Oh My Zsh, Nix-only stacks) that obscure configuration decisions. This project combines the cross-platform templating and 1Password integration of `chezmoi` with a capability-oriented, Lua-consistent architecture and a first-class diagnostic CLI (`dotfiles status` / `dotfiles doctor`) that actively detects system-level drift and interference.

---

## 2. Current Scope (macOS v1)

### 2.1 What We're Building Right Now

A complete, modular macOS environment structured by **capability**, with first-class support for `personal` and `work` profiles and an extensible foundation for Linux and Windows.

**Includes:**
1. **Deployment & Profile Engine:** `chezmoi` source tree + untracked per-machine `machine.lua` profile (`personal` / `work`, capability adapters, `managed` vs `external` ownership modes).
2. **Single Source of Truth for Theme & Styles:** Shared Lua design tokens (`theme.lua`) consumed directly by Lua tools (Neovim, Rex, Hammerspoon) and rendered for non-Lua tools (Zsh prompt, `fzf`, `delta`/`jj`).
3. **Core Cross-Platform Stack:**
   - **VCS:** JJ (`jj`) on top of Git (`~/.config/jj/conf.d/`, minimal `~/.gitconfig` with `[include]` / `[includeIf]`).
   - **Editor:** Modular Lua-based Neovim configuration.
   - **Shell:** Hand-crafted Zsh configuration (no Oh My Zsh, no Starship), custom JJ-first prompt (falling back to Git), explicit `SHARE_HISTORY` hygiene, and `fzf`-powered `Ctrl-R` interactive history search.
   - **Secrets:** 1Password CLI (`op`) integration + 1Password SSH agent for SSH and JJ/Git commit signing.
   - **Packages & Runtimes:** Declarative Homebrew (`Brewfile` split by profile/capability) + `mise` runtime version management + modern CLI toolkit (`rg`, `fd`, `fzf`, `zoxide`, `bat`, `eza`, `delta`, `jq`, `direnv`).
   - **Notes & Workflows:** Portable `~/.local/bin/` scripts (e.g., `note` quick-capture to Obsidian Markdown vault).
4. **macOS Thin Adapters:**
   - **Terminal / Multiplexer:** Rex (Lua config + persistent server/client sessions).
   - **Window Management & Hotkeys (`wm`):** Hammerspoon (Lua).
   - **Key Remapping (`keymap`):** Kanata (single cross-platform config for macOS/Linux/Windows).
   - **Launcher:** Alfred workflows wired as thin triggers to `~/.local/bin/` scripts.
   - **System Defaults (`system`):** Declarative macOS `defaults` (key repeat speed, initial key repeat, press-and-hold disabled, cursor/trackpad, Dock/Finder).
5. **Control Plane CLI (`dotfiles`):** Lua CLI implementing `dotfiles status` and `dotfiles doctor` (with structured output / `--json` and troubleshooting probes for system drift, hotkey collisions, macOS permissions, PATH shadowing, and SSH agent health).

### 2.2 Out of Scope

- ~~Linux & Windows OS adapters (WezTerm, Rofi/Flow Launcher, `winget`/`scoop`, Linux system settings)~~ → **TODO: Phase 4 (Cross-Platform Expansion)**
- ~~Interactive TUI renderer for `dotfiles doctor` / `dotfiles status`~~ → **TODO: Phase 5 (Interactive TUI)**
- ~~Obsidian vault content syncing (handled separately by Obsidian Sync / Git / Syncthing)~~ → **Never (vault content lives outside dotfiles)**
- ~~Automated MDM bypass or privileged corporate policy overrides~~ → **Never**

---

## 3. Functional Requirements

| # | Requirement | Priority | Notes |
|---|-------------|----------|-------|
| FR-1 | **Capability Abstraction:** Every managed domain (`terminal`, `editor`, `vcs`, `shell`, `notes`, `launcher`, `secrets`, `keymap`, `wm`, `system`, `packages`) must be configured behind a capability boundary with swappable OS adapters. | Must have | Thin OS adapters, thick cross-platform core. |
| FR-2 | **Machine Profiles & Disallowed Tools:** A per-machine local config (`machine.lua`) must select a profile (`personal`, `work`) and allow disabling any capability (`adapter = "none"`) so disallowed tools are never installed or flagged as errors. | Must have | Untracked by VCS. |
| FR-3 | **Ownership Modes (`managed` vs `external`):** Each capability must support `managed` (dotfiles installs + configures) and `external` (company/MDM owns installation; dotfiles never installs/overwrites, only verifies health and optionally layers personal tweaks). | Must have | Critical for corporate laptops. |
| FR-4 | **Layered Non-Destructive Overrides:** Every tool config must support `core → profile → local` layering via native include mechanisms (`conf.d`, `local.d`, `[include]`, `pcall(require, "local")`) so company-managed settings coexist without conflict. | Must have | Never clobber unmanaged machine files. |
| FR-5 | **Unified Lua Theme & Style Tokens:** A single `theme.lua` module must define palette, font family/size, and UI tokens; Neovim, Rex, and Hammerspoon must consume it directly, and non-Lua tools (`zsh`, `fzf`, `delta`) must derive their colors from it. | Must have | Single place to switch themes/styles. |
| FR-6 | **Hand-Crafted Zsh + JJ-First Prompt + History:** Zsh must run without Oh My Zsh or Starship, display a custom JJ-first prompt (Git fallback), enable `SHARE_HISTORY` with deduplication and `HIST_IGNORE_SPACE`, and bind `Ctrl-R` to `fzf` over native Zsh history. | Must have | Fast shell startup (< 150ms). |
| FR-7 | **JJ + Git Configuration:** JJ must be configured via `~/.config/jj/conf.d/` with colocated Git compatibility, minimal `~/.gitconfig`, and SSH commit signing via 1Password. | Must have | Supports separate personal/work identities. |
| FR-8 | **1Password (`op`) Secrets Integration:** Zero plaintext secrets in repo; `chezmoi` templates must resolve secrets via `op`, and SSH/commit signing must use the 1Password SSH agent when enabled. | Must have | Respects `external` mode / account selection on work machines. |
| FR-9 | **Portable Workflows (Alfred → Obsidian):** Quick-capture note workflows must live in standalone executable scripts (`~/.local/bin/note`) targeting plain Markdown files, with Alfred acting solely as a thin hotkey/input trigger. | Must have | Easily portable to Rofi/Flow Launcher later. |
| FR-10 | **Declarative macOS System Defaults:** OS settings (including `KeyRepeat`, `InitialKeyRepeat`, `ApplePressAndHoldEnabled`, cursor/trackpad speed, Dock, Finder) must be defined declaratively so the same spec drives both application and drift detection. | Must have | |
| FR-11 | **`dotfiles status` Command:** Must report JJ repo state, active OS & profile, resolved capability adapters + ownership modes, and `chezmoi` config drift. | Must have | Supports human table and `--json`. |
| FR-12 | **`dotfiles doctor` Diagnostic Engine:** Must run per-capability health and troubleshooting probes (packages, permissions, macOS defaults drift, hotkey collisions, PATH shadowing, SSH agent health, history health) and return structured findings with cause and remediation hints. | Must have | Supports `--json` (TUI-ready) and `--fix` for safe auto-remediations. |
| FR-13 | **Lua Consistency:** Neovim, Rex, Hammerspoon, theme tokens, machine config, and the `dotfiles` CLI must all be written in Lua. | Should have | Minimizes context switching across configs. |

---

## 4. Non-Functional Requirements

| # | Requirement | Target | Notes |
|---|-------------|--------|-------|
| NFR-1 | **Zsh Interactive Startup Time** | < 150ms (p95) on Apple Silicon | Measured via `hyperfine 'zsh -i -c exit'`. |
| NFR-2 | **Prompt Render Latency** | < 30ms in medium repos | JJ/Git status must not block interactive typing. |
| NFR-3 | **`dotfiles doctor` Execution Time** | < 2s for full local check suite | Probes run cleanly with timeouts; no unnecessary network calls. |
| NFR-4 | **Secret Hygiene** | 0 secrets in VCS history | Enforced by templating via `op` + `.gitignore` rules for `*.local` and `machine.lua`. |
| NFR-5 | **Idempotency** | 100% repeatable `apply` & `doctor --fix` | Running apply twice produces zero unintended diffs or side effects. |
| NFR-6 | **Cross-Platform Portability** | Zero macOS-only assumptions in `core/` | All OS-specific paths, commands, and defaults isolated under `adapters/<os>/`. |

---

## 5. Success Metrics

| Metric | Target | Measurement |
|--------|--------|-------------|
| Fresh macOS bootstrap time | < 15 minutes (excluding large app downloads) | Timed clean-machine / VM setup via bootstrap script + `chezmoi apply` |
| `dotfiles doctor` pass rate on configured machine | 100% `ok` or `skipped (profile)` | `dotfiles doctor --json` exits `0` with zero `fail` / `warn` |
| Work profile safety | 0 disallowed packages installed; 0 company configs clobbered | Verified by dry-run (`chezmoi diff` + `dotfiles doctor`) under `profile = "work"` |
| Zsh startup latency | < 150ms | `hyperfine --warmup 3 'zsh -i -c exit'` |
| Theme propagation | 1 file edit updates all Lua + rendered configs | Editing `theme.lua` + `chezmoi apply` updates Neovim, Rex, Hammerspoon, Zsh, `fzf` |

---

## 6. Corrections and Decisions

| # | What We Tried | Why It Was Wrong | What We Do Instead | Why Not To Revisit |
|---|--------------|------------------|--------------------|--------------------|
| 1 | Starship as cross-platform shell prompt | Too opinionated out of the box; hides prompt logic behind presets and conflicts with the goal of owning all config decisions | Hand-crafted native Zsh prompt (JJ-first, Git fallback) styled from `theme.lua` | The project explicitly values full ownership of config decisions and minimal abstraction over shell behavior. |
| 2 | `tmux` as terminal multiplexer on macOS | Redundant with Rex's built-in client-server persistent sessions and scriptable `rex` CLI | Use Rex as unified `terminal` capability (emulator + multiplexer) on macOS | Rex already provides persistent server-client multiplexing and Lua configuration; adding `tmux` introduces double-prefix keybind friction with no benefit on macOS. |
| 3 | Monolithic single-profile dotfiles | Breaks on corporate laptops where tools may be disallowed or MDM-managed, causing constant manual hacks and broken health checks | Machine profiles (`personal` / `work`), `managed` vs `external` modes, and layered `local.d` includes | Enterprise/personal coexistence is a structural requirement; retrofitting profiles onto monolithic configs is error-prone. |
| 4 | Minimal `kickstart`-style Neovim config | Coming from LazyVim, rebuilding LSP, completion, and navigation from scratch created daily friction | Use LazyVim synced to `shared/theme.lua` with `local.lua` override support | Productivity and familiar LazyVim workflows outweigh hand-rolling boilerplate plugin wiring. |
| 5 | 1Password for both personal and work profiles | Personal 1Password requires a paid subscription while Bitwarden offers a free personal tier with CLI and SSH agent | Bitwarden (`bw`) for `personal` profile, 1Password (`op`, `mode = "external"`) for `work` profile | Capability adapters let personal and work machines use the right secrets manager without duplicating config logic. |

---

## 7. Resolved Decisions

| # | Decision | Resolution |
|---|---------|-----------|
| 1 | Dotfile deployment engine | `chezmoi` under the hood, fronted by our custom Lua `dotfiles` CLI (`status` / `doctor`). |
| 2 | Primary shell | Zsh (default on macOS, POSIX-compatible for work scripts, fast without frameworks). |
| 3 | Zsh history sharing & `Ctrl-R` | `SHARE_HISTORY` across panes/tabs + `fzf` wired to native Zsh history for `Ctrl-R`. |
| 4 | Secrets manager | 1Password CLI (`op`) + 1Password SSH agent. |
| 5 | Terminal / multiplexer (macOS) | Rex (Lua-configured, persistent sessions). |
| 6 | Window management & macOS automation | Hammerspoon (Lua). |
| 7 | Version control | JJ (`jj`) colocated on top of Git. |
| 8 | Architecture diagrams | Mermaid. |
| 9 | Key remapping (`keymap`) | **Kanata** - single cross-platform configuration across macOS, Linux, and Windows. |
| 10 | Neovim starting point | Minimal modular Lua (`kickstart`-style) - full ownership of every line. |
| 11 | Lua runtime for `dotfiles` CLI | **LuaJIT** - matches Neovim's Lua dialect and provides fast startup. |
| 12 | Initial theme palette | **Tokyo Night** in `shared/themes/tokyonight.lua`. |

---

## 8. Open Decisions

| # | Decision | Impact | Who Decides |
|---|---------|--------|-------------|
| 1 | Primary monospace font family & size in `shared/theme.lua` (interim: `JetBrainsMono Nerd Font`, size `13`) | Typography across Rex, Neovim, and Hammerspoon | Owner |
