# Dotfiles — Technical Architecture

> **Version:** 1.0  
> **Last updated:** 2026-11-25  
> **Status:** Draft  
> **Current scope:** Phase 0–3 — macOS personal + work profiles, capability-based architecture, `chezmoi` deployment, shared Lua theme/style tokens, hand-crafted Zsh + JJ/Git + Neovim + Rex + Hammerspoon + Alfred/Obsidian workflows + 1Password (`op`) secrets, macOS system defaults, and Lua `dotfiles` CLI (`status` / `doctor`).

---

## 1. System Overview

The system separates **declarative configuration & shared design tokens** (source of truth in this repository), **deployment & secret rendering** (`chezmoi`), and **introspection & troubleshooting** (Lua `dotfiles` CLI). All OS-specific behavior is isolated behind capability adapters selected by a per-machine untracked profile (`machine.lua`).

```mermaid
flowchart TD
  subgraph Repo["Dotfiles Repository (JJ + Git)"]
    Theme["shared/theme.lua<br/>(Palette, Fonts, Tokens)"]
    ChezmoiSrc["home/ (chezmoi source)<br/>Templates & Layered Configs"]
    CoreScripts["scripts/ (~/.local/bin)<br/>Portable Workflows (note, etc.)"]
    CLI["cli/ (Lua dotfiles CLI)<br/>status | doctor | probes"]
    PkgManifests["packages/<br/>Brewfiles & mise.toml"]
  end

  MachineCfg["~/.config/dotfiles/machine.lua<br/>(Untracked: profile, os, modes)"]
  OP["1Password (op CLI + SSH Agent)"]
  Chezmoi["chezmoi Engine<br/>(render, diff, apply)"]

  subgraph Target["Target Machine (~/)"]
    LuaTools["Lua Tools<br/>Neovim | Rex | Hammerspoon"]
    NonLua["Rendered Configs<br/>Zsh | JJ | Git | fzf | delta"]
    MacAdapters["macOS Adapters<br/>Alfred | Keymap | defaults"]
    LocalOverrides["Untracked Local Overrides<br/>local.d/ | 99-local.toml | local.lua"]
  end

  MachineCfg --> Chezmoi
  MachineCfg --> CLI
  Theme --> ChezmoiSrc
  Theme --> LuaTools
  OP --> Chezmoi
  ChezmoiSrc --> Chezmoi
  CoreScripts --> Chezmoi
  Chezmoi --> LuaTools
  Chezmoi --> NonLua
  Chezmoi --> MacAdapters
  LocalOverrides -.-> LuaTools
  LocalOverrides -.-> NonLua
  CLI -->|"inspects & troubleshoots"| Target
  CLI -->|"reads drift"| Chezmoi
  CLI -->|"reads repo state"| Repo
  PkgManifests --> CLI
```

---

## 2. Data Flow

### 2.1 Bootstrap & Apply Flow (`chezmoi apply`)

```mermaid
sequenceDiagram
  participant User
  participant Machine as machine.lua
  participant Chezmoi as chezmoi
  participant OP as 1Password (op)
  participant Target as Home (~/)

  User->>Machine: Ensure profile & capability modes exist
  User->>Chezmoi: chezmoi diff / chezmoi apply
  Chezmoi->>Machine: Read profile, OS, capability flags
  alt secrets.mode != "disabled"
    Chezmoi->>OP: Resolve {{ onepasswordRead ... }} templates
    OP-->>Chezmoi: Secret values (in-memory only)
  end
  Chezmoi->>Target: Render configs & link ~/.local/bin scripts
  Chezmoi->>Target: Run run_onchange_ hooks (only for managed capabilities)
  User->>Target: Run `dotfiles doctor` to verify health
```

**Error paths & fallbacks:**
- If `machine.lua` is missing on a brand-new machine, `chezmoi` prompts interactively (via `.chezmoi.toml.tmpl`) to create initial profile data (`personal` vs `work`).
- If `secrets` is disabled or `op` is locked, templates guarded by capability flags skip secret-dependent files gracefully and `dotfiles doctor` reports an actionable `op signin` hint rather than silently writing broken files.
- Capabilities marked `mode = "external"` are skipped by package installation hooks (`Brewfile` / `run_onchange_`).

### 2.2 Diagnostic & Troubleshooting Flow (`dotfiles doctor`)

```mermaid
flowchart LR
  Cmd["dotfiles doctor [--json] [--fix] [--cap <name>]"] --> Loader["Load machine.lua & capability registry"]
  Loader --> Filter["Filter active capabilities<br/>(skip disabled, respect managed/external)"]
  Filter --> Probes["Execute Probes<br/>(packages, defaults, permissions, PATH, hotkeys, ssh-agent, drift)"]
  Probes --> Findings["Structured Findings[]<br/>{id, capability, status, expected, actual, cause, fix, auto_fixable}"]
  Findings -->|--json| JSONOut["JSON stdout (scripts & future TUI)"]
  Findings -->|default| TableOut["Colored CLI summary + troubleshooting hints"]
  Findings -->|--fix| Remediate["Run safe auto_fixable commands + re-verify"]
```

### 2.3 Portable Workflow Flow (Alfred → Obsidian Quick Note)

```mermaid
flowchart LR
  Trigger["Alfred Hotkey / Keyword<br/>(macOS thin adapter)"] -->|"passes args"| Script["~/.local/bin/note<br/>(Portable core script)"]
  Script -->|"reads vault path from env/config"| Vault["Obsidian Vault<br/>(Plain Markdown Daily Note / Inbox)"]
```

On future Linux/Windows machines, only the left-most trigger changes (Rofi/Vicinae or Flow Launcher); `~/.local/bin/note` remains unchanged.

---

## 3. Data Models & Schemas

*Note: A relational SQL database schema is not applicable for this project because it is a local CLI/configuration repository with no server database. Below are the canonical Lua schemas that govern machine state, theme tokens, system defaults, and diagnostic findings.*

### 3.1 Machine Profile Schema (`~/.config/dotfiles/machine.lua`)

```lua
---@class CapabilityConfig
---@field adapter string          -- e.g. "rex", "1password", "alfred", "none"
---@field mode "managed"|"external"|"disabled"
---@field opts? table<string, any> -- adapter-specific options (e.g. { account = "work" })

---@class MachineConfig
---@field profile "personal"|"work"
---@field os "macos"|"linux"|"windows"
---@field theme string            -- theme name in shared/themes/<name>.lua
---@field obsidian_vault? string  -- path to local Obsidian vault
---@field capabilities table<string, CapabilityConfig>
```

### 3.2 Shared Theme Token Schema (`shared/theme.lua`)

```lua
---@class ThemeTokens
---@field name string
---@field appearance "dark"|"light"
---@field font { family: string, size: number, line_height: number }
---@field colors {
---  bg: string, bg_alt: string, bg_float: string,
---  fg: string, fg_muted: string, fg_subtle: string,
---  border: string, selection: string, cursor: string,
---  accent: string, accent_alt: string,
---  ok: string, warn: string, err: string, info: string,
---  ansi: string[] -- 16-color terminal palette (0..15)
---}
```

### 3.3 Diagnostic Finding Schema (`dotfiles doctor` Output)

```lua
---@class DiagnosticFinding
---@field id string               -- stable dot-delimited ID, e.g. "macos.key_repeat"
---@field capability string       -- e.g. "system", "secrets", "shell", "wm"
---@field status "ok"|"warn"|"fail"|"skipped"
---@field summary string          -- short human-readable status line
---@field expected? any           -- expected value/state
---@field actual? any             -- observed value/state
---@field cause? string           -- likely root cause (e.g. "macOS update reset setting")
---@field hint? string            -- human-readable troubleshooting instruction
---@field fix_cmd? string         -- shell command to remediate
---@field auto_fixable boolean    -- whether `dotfiles doctor --fix` is allowed to run fix_cmd
```

### 3.4 Declarative macOS Defaults Schema (`adapters/macos/defaults.lua`)

```lua
---@class MacOSDefault
---@field id string               -- e.g. "macos.key_repeat"
---@field domain string           -- e.g. "NSGlobalDomain", "com.apple.dock"
---@field key string              -- e.g. "KeyRepeat"
---@field type "int"|"float"|"bool"|"string"
---@field value number|boolean|string
---@field restart_app? string     -- optional process to restart after change (e.g. "Dock", "Finder")
---@field description string
```

---

## 4. Project Structure

```text
dotfiles/
├── docs/                                   # Project specifications (source of truth)
│   ├── ONBOARDING.md                       # Fast orientation summary
│   ├── PRD.md                              # Product requirements
│   ├── ARCHITECTURE.md                     # Technical architecture (this file)
│   └── PLAN.md                             # Phased implementation plan
├── shared/                                 # Cross-tool Lua modules (single source of truth)
│   ├── theme.lua                           # Active theme loader + token contract
│   ├── themes/                             # Named palettes (e.g. tokyonight.lua)
│   └── capabilities.lua                    # Canonical capability registry & defaults
├── cli/                                    # Custom Lua `dotfiles` CLI
│   ├── bin/dotfiles                        # Executable entry point (linked to ~/.local/bin/dotfiles)
│   ├── lib/
│   │   ├── machine.lua                     # Loads ~/.config/dotfiles/machine.lua
│   │   ├── runner.lua                      # Subprocess runner + exit code capture
│   │   ├── format.lua                      # Human colored table & --json renderers
│   │   ├── status.lua                      # `dotfiles status` implementation
│   │   └── doctor.lua                      # `dotfiles doctor` orchestrator & --fix runner
│   └── probes/                             # Modular diagnostic probes per capability
│       ├── packages.lua                    # Homebrew / mise / PATH shadowing checks
│       ├── shell.lua                       # Zsh startup, HISTFILE, fzf binding checks
│       ├── vcs.lua                         # JJ + Git config & signing checks
│       ├── secrets.lua                     # op CLI auth & 1Password SSH agent checks
│       ├── macos_defaults.lua              # Reads `defaults` vs adapters/macos/defaults.lua
│       ├── macos_permissions.lua           # Accessibility / Input Monitoring checks
│       ├── macos_hotkeys.lua               # Spotlight / Mission Control collision checks
│       └── drift.lua                       # chezmoi status / repo JJ status checks
├── adapters/                               # OS-specific declarations & glue
│   └── macos/
│       ├── defaults.lua                    # Declarative macOS system preferences
│       ├── Brewfile.core                   # Core CLI tools (jj, nvim, fzf, rg, fd, mise, etc.)
│       ├── Brewfile.personal               # Personal GUI apps (Alfred, Obsidian, etc.)
│       ├── Brewfile.work                   # Optional work-safe additions
│       └── alfred/                         # Exported thin Alfred workflow definitions
├── scripts/                                # Portable user workflow scripts (~/.local/bin/)
│   ├── note                                # Quick-capture note to Obsidian Markdown vault
│   └── theme-export                        # Helper to emit shell/fzf/delta snippets from theme.lua
├── home/                                   # chezmoi source directory (.chezmoiroot points here)
│   ├── .chezmoi.toml.tmpl                  # Machine bootstrap prompt & template data
│   ├── .chezmoiignore.tmpl                 # Excludes disabled/OS-mismatched files
│   ├── dot_zshrc.tmpl                      # Minimal Zsh entry point (loads modular zsh/ + local.d/)
│   ├── dot_gitconfig.tmpl                  # Minimal Git config with [include] / [includeIf]
│   ├── dot_config/
│   │   ├── zsh/
│   │   │   ├── 10-history.zsh              # SHARE_HISTORY, dedup, HIST_IGNORE_SPACE
│   │   │   ├── 20-prompt.zsh               # Hand-crafted JJ-first prompt (Git fallback)
│   │   │   ├── 30-fzf.zsh                  # Ctrl-R history search + theme colors
│   │   │   ├── 40-aliases.zsh              # Concise core aliases & PATH order
│   │   │   └── local.d/                    # Untracked drop-in dir for company/machine hooks
│   │   ├── jj/
│   │   │   └── conf.d/
│   │   │       ├── 10-base.toml.tmpl       # Core JJ UX, aliases, revsets, diff
│   │   │       └── 50-profile.toml.tmpl    # Profile-specific identity & signing
│   │   ├── nvim/                           # Modular Lua Neovim config (requires shared/theme.lua)
│   │   ├── rex/                            # Rex Lua config (requires shared/theme.lua)
│   │   ├── mise/
│   │   │   └── config.toml                 # Global tool runtimes (lua/luajit, node, etc.)
│   │   └── dotfiles/
│   │       └── machine.lua.example         # Documented template for local machine.lua
│   ├── dot_hammerspoon/                    # Hammerspoon Lua config (wm + hotkeys + theme)
│   │   ├── init.lua
│   │   ├── wm.lua
│   │   └── hotkeys.lua
│   └── run_onchange_after_macos-defaults.sh.tmpl # Applies adapters/macos/defaults.lua when managed
├── .chezmoiroot                            # Contains "home" so repo root stays clean
├── .gitignore                              # Ignores *.local, machine.lua, secrets, OS junk
└── bootstrap.sh                            # Minimal first-run script for a fresh macOS machine
```

---

## 5. CLI Interface Design (`dotfiles`)

*Note: HTTP REST endpoints are not applicable; the `dotfiles` CLI is the primary programmatic interface.*

| Command | Flags | Exit Codes | Description |
|---------|-------|------------|-------------|
| `dotfiles status` | `--json` | `0` ok, `1` drift/dirty | Prints JJ repo state, active profile, resolved capabilities (`adapter` + `mode`), and `chezmoi` drift summary. |
| `dotfiles doctor` | `--json`, `--fix`, `--cap <name>`, `--strict` | `0` all ok/skipped, `1` failures present, `2` warnings present (with `--strict`) | Runs registered diagnostic probes for active capabilities, reports root causes & hints, and optionally runs safe auto-fixes. |
| `dotfiles apply` | `--dry-run` | mirrors `chezmoi` | Thin convenience wrapper around `chezmoi diff` / `chezmoi apply` (and optional `defaults` sync). |
| `dotfiles theme` | `[name]` | `0` ok, `1` invalid | Displays active theme tokens or previews a named theme from `shared/themes/`. |

### JSON Output Contract (`dotfiles doctor --json`)

```json
{
  "version": 1,
  "os": "macos",
  "profile": "personal",
  "summary": { "ok": 12, "warn": 1, "fail": 0, "skipped": 2 },
  "findings": [
    {
      "id": "macos.key_repeat",
      "capability": "system",
      "status": "warn",
      "summary": "KeyRepeat drifted from configured value",
      "expected": 2,
      "actual": 6,
      "cause": "macOS update or System Settings overwrite",
      "hint": "Re-apply macOS defaults or run `dotfiles doctor --fix`",
      "fix_cmd": "defaults write NSGlobalDomain KeyRepeat -int 2",
      "auto_fixable": true
    }
  ]
}
```

---

## 6. Key Technical Decisions

| # | Decision | Options Considered | Choice | Rationale |
|---|---------|-------------------|--------|-----------|
| 1 | Config deployment & templating | `chezmoi`, GNU Stow, 100% custom Lua | `chezmoi` + custom Lua CLI | `chezmoi` solves cross-platform rendering, diffing, and `op` secret injection cleanly across macOS/Linux/Windows; our Lua CLI focuses on profiles, status, and deep troubleshooting. |
| 2 | `.chezmoiroot = home` | Chezmoi files at repo root vs isolated `home/` | Isolated `home/` | Keeps repo root clean for `docs/`, `cli/`, `shared/`, `adapters/`, and `scripts/`. |
| 3 | Lua as unifying language | Shell + Python + Lua mix vs Lua-first | Lua-first | Neovim, Rex, and Hammerspoon are already Lua; writing `shared/theme.lua`, `machine.lua`, and `cli/` in Lua keeps one syntax and lets Lua tools directly `require()` shared modules. |
| 4 | Layered includes over monolithic files | Single generated config vs `conf.d` / `local.d` includes | Native layered includes | Allows corporate/MDM-managed configs to coexist with personal configs without merge conflicts or overwrites. |
| 5 | Declarative `defaults.lua` | Imperative shell script (`macos.sh`) vs declarative Lua table | Declarative Lua table | Single definition drives both applying settings and `dotfiles doctor` drift detection. |
| 6 | Structured JSON contract in `doctor` | Plain text echo scripts vs structured Lua tables + `--json` | Structured tables + `--json` | Makes diagnostics testable, scriptable (e.g. from Rex/Alfred), and ready for a future TUI renderer with zero engine rewrite. |
| 7 | Key remapping (`keymap`) | Karabiner-Elements vs Kanata | Kanata | Single cross-platform `.kbd` config works across macOS, Linux, and Windows without rewriting layers per OS. |
| 8 | Lua runtime for `cli/` | LuaJIT vs Lua 5.4 | LuaJIT | Fast startup and identical Lua dialect to Neovim. |
| 9 | Neovim base & initial theme | LazyVim vs minimal Lua; various themes | Minimal modular Lua (`kickstart`-style) + Tokyo Night | Keeps full config ownership consistent with the rest of the repo; Tokyo Night provides crisp dark tokens in `shared/themes/tokyonight.lua`. |

---

## 7. Security Architecture

### Authentication & Secrets

| Component | Technology | Responsibility |
|-----------|-----------|----------------|
| Secret storage & retrieval | 1Password (`op` CLI) | Stores all tokens, API keys, and private keys; injected into rendered configs only at `chezmoi apply` time. |
| SSH & commit signing | 1Password SSH Agent | Serves SSH keys for Git/JJ remotes and commit signing without writing unencrypted private keys to disk. |
| Profile isolation | `machine.lua` (`account` option) | Separates personal vs work 1Password accounts/vaults so work credentials never leak into personal configs or vice versa. |

### Trust Boundaries & Rules

- **Zero secrets in Git/JJ:** `.gitignore` blocks `*.local`, `machine.lua`, `.env*`, and private key extensions.
- **No silent privilege escalation:** `dotfiles doctor --fix` never runs `sudo` silently; privileged fixes are marked `auto_fixable = false` and printed as explicit hints for the user to review and run.
- **Corporate boundary:** Capabilities marked `external` are read-only for package/install operations.

---

## 8. Environment Variables

| Variable | Scope | Description | Example |
|----------|-------|-------------|---------|
| `DOTFILES_DIR` | User shell | Absolute path to this repository | `/Users/leightonpitman/Dev/Projects/dotfiles` |
| `DOTFILES_MACHINE_CONFIG` | User shell | Override path to `machine.lua` | `~/.config/dotfiles/machine.lua` |
| `SSH_AUTH_SOCK` | User shell | Points to 1Password SSH agent socket (when `secrets` active) | `~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock` |
| `OBSIDIAN_VAULT` | User shell | Target Markdown vault directory for `~/.local/bin/note` | `~/Documents/Vault` |
| `HISTFILE` | Zsh | XDG-compliant Zsh history file path | `~/.local/state/zsh/history` |
| `FZF_DEFAULT_OPTS` | Zsh | Theme colors & layout derived from `shared/theme.lua` | `--height 40% --layout=reverse ...` |
| `XDG_CONFIG_HOME` | User shell | Standard config root for cross-platform tools | `~/.config` |
| `XDG_STATE_HOME` | User shell | Standard state root (history, logs) | `~/.local/state` |

---

## 9. Error Handling

| Code | Meaning | When |
|------|---------|------|
| `ERR_MACHINE_CONFIG_MISSING` | `machine.lua` not found | Running `dotfiles` before bootstrap; prints setup command to generate from `machine.lua.example`. |
| `ERR_MACHINE_CONFIG_INVALID` | Syntax/schema error in `machine.lua` | Prints file path + Lua error line; aborts before applying or mutating anything. |
| `ERR_ADAPTER_UNKNOWN` | Capability references an unknown adapter | Fails fast with list of valid adapters for the current OS. |
| `ERR_PROBE_TIMEOUT` | A diagnostic probe exceeded its timeout | Marks that specific probe `warn` with timeout message; continues running remaining probes. |
| `ERR_EXTERNAL_MUTATION_BLOCKED` | Attempted install/fix on an `external` capability | Refuses mutation and logs why (owned by company/MDM). |

### Resilience Policy

- Diagnostic probes in `dotfiles doctor` are **isolated via `pcall`**: a failure or missing binary in one probe never crashes the rest of the diagnostic run.
- `dotfiles doctor --fix` only executes findings with `auto_fixable == true` and re-runs the affected probe afterward to confirm resolution.

---

## 10. Design System Tokens

Shared visual tokens live in `shared/theme.lua` (replacing CSS custom properties for terminal/editor/WM tools):

```lua
-- Conceptual structure in shared/themes/<name>.lua
return {
  name = "default",
  appearance = "dark",
  font = {
    family = "JetBrainsMono Nerd Font", -- exact font finalized in Phase 1
    size = 13,
    line_height = 1.2,
  },
  colors = {
    bg = "#1a1b26",
    bg_alt = "#16161e",
    bg_float = "#1f2335",
    fg = "#c0caf5",
    fg_muted = "#565f89",
    border = "#292e42",
    selection = "#283457",
    accent = "#7aa2f7",
    ok = "#9ece6a",
    warn = "#e0af68",
    err = "#f7768e",
    info = "#7dcfff",
  },
}
```

- **Direct Lua consumers:** Neovim, Rex, Hammerspoon (`package.path` includes `$DOTFILES_DIR/shared/?.lua`).
- **Rendered consumers:** `chezmoi` templates / `scripts/theme-export` generate color variables for Zsh prompt, `fzf` (`FZF_DEFAULT_OPTS`), and `delta`.

---

## 11. Infrastructure & Deployment

| Component | Platform | Notes |
|-----------|----------|-------|
| Source repository | Local macOS + Git remote (via JJ) | Colocated JJ/Git repo at `/Users/leightonpitman/Dev/Projects/dotfiles`. |
| Config deployment | Local host (`chezmoi`) | Pulled and applied per machine via `bootstrap.sh` / `chezmoi apply`. |
| Package installation | Homebrew + `mise` (macOS) | Split into `Brewfile.core`, `Brewfile.personal`, `Brewfile.work`; skipped for `external` capabilities. |
| Future CI (optional) | GitHub Actions (macOS/Linux runners) | Lint Lua (`stylua`/`luacheck`), validate `chezmoi` templates, run `dotfiles doctor` unit tests. |

---

## 12. Corrections and Decisions

| # | What We Tried | Why It Was Wrong | What We Do Instead | Why Not To Revisit |
|---|--------------|------------------|--------------------|--------------------|
| 1 | Using Starship for cross-platform prompt | Too opinionated; hides formatting and VCS logic behind third-party presets | Hand-crafted native Zsh prompt (`20-prompt.zsh`) that is JJ-first with Git fallback | Owning prompt behavior and minimizing opaque dependencies is a core project opinion. |
| 2 | Putting `chezmoi` source files at repo root | Clutters root with `dot_*` files mixed alongside `docs/`, `cli/`, and `shared/` | Set `.chezmoiroot` to `home` | Separating `home/` from repo tooling keeps the repository readable and prevents `chezmoi` from scanning docs/CLI code. |
| 3 | Imperative `macos-defaults.sh` script | Can apply settings, but cannot detect when macOS updates or MDM silently reset them | Declarative `adapters/macos/defaults.lua` consumed by both apply and `dotfiles doctor` | Duplicating defaults in two places guarantees drift between what is applied and what `doctor` checks. |

---

## 13. Open Architecture Decisions

| # | Decision | Affects | Options | Current Choice |
|---|---------|---------|---------|---------------|
| 1 | Primary monospace font family & size | `shared/theme.lua` (Rex, Neovim, Hammerspoon) | JetBrainsMono Nerd Font, Maple Mono, Berkeley Mono, etc. | `JetBrainsMono Nerd Font` (size `13`, interim) |

---

## 14. Future Architecture (TODO)

- **Phase 4 — Cross-Platform Adapters:** Add `adapters/linux/` (Rex server / WezTerm, Rofi/Vicinae, Kanata, apt/pacman/Brew) and `adapters/windows/` (WezTerm or WSL2 Zsh, Flow Launcher, Kanata, `winget`/`scoop`).
- **Phase 5 — Interactive TUI:** Build an interactive TUI renderer consuming `dotfiles doctor --json` and `dotfiles status --json` (with drill-down into findings and interactive one-key `--fix`).
- **Phase 6 — Automated Tests & CI:** Lua unit tests for `cli/lib/` and `cli/probes/` with mocked command runners, plus template rendering tests in CI.

---

*[End of ARCHITECTURE.md]*
