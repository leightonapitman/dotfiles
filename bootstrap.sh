#!/usr/bin/env bash
set -euo pipefail

# Minimal fresh-macOS bootstrap entry point.
# Installs Homebrew and chezmoi if missing, ensures ~/.config/dotfiles/machine.lua
# exists, then hands off to chezmoi and the Lua `dotfiles` CLI.

DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
MACHINE_CFG="${DOTFILES_MACHINE_CONFIG:-$HOME/.config/dotfiles/machine.lua}"

log() {
  printf '[bootstrap] %s\n' "$*"
}

if [[ "$(uname -s)" != "Darwin" ]]; then
  log "bootstrap.sh currently targets macOS (Darwin). See docs/ARCHITECTURE.md for future OS adapters."
  exit 1
fi

if ! command -v brew >/dev/null 2>&1; then
  log "Homebrew not found. Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi
fi

if ! command -v chezmoi >/dev/null 2>&1; then
  log "Installing chezmoi..."
  brew install chezmoi
fi

if ! command -v luajit >/dev/null 2>&1; then
  log "Installing luajit (runtime for dotfiles CLI)..."
  brew install luajit
fi

if [[ ! -f "$MACHINE_CFG" ]]; then
  mkdir -p "$(dirname "$MACHINE_CFG")"
  cp "$DOTFILES_DIR/home/dot_config/dotfiles/machine.lua.example" "$MACHINE_CFG"
  log "Created $MACHINE_CFG from template. Review profile (personal/work) and capability modes before applying."
fi

mkdir -p "$HOME/.local/bin"
ln -sf "$DOTFILES_DIR/cli/bin/dotfiles" "$HOME/.local/bin/dotfiles"
ln -sf "$DOTFILES_DIR/scripts/theme-export" "$HOME/.local/bin/theme-export"
ln -sf "$DOTFILES_DIR/scripts/note" "$HOME/.local/bin/note"
ln -sf "$DOTFILES_DIR/scripts/obs" "$HOME/.local/bin/obs"
ln -sf "$DOTFILES_DIR/scripts/mdh" "$HOME/.local/bin/mdh"
ln -sf "$DOTFILES_DIR/scripts/todo" "$HOME/.local/bin/todo"
ln -sf "$DOTFILES_DIR/scripts/timer" "$HOME/.local/bin/timer"
ln -sf "$DOTFILES_DIR/scripts/apply-rex-settings" "$HOME/.local/bin/apply-rex-settings"

log "Initializing chezmoi from $DOTFILES_DIR..."
chezmoi init --source "$DOTFILES_DIR"

log "Done! Next steps:"
log "  1. Edit $MACHINE_CFG if needed"
log "  2. Preview changes: chezmoi diff"
log "  3. Apply configs:   dotfiles apply"
log "  4. Verify health:   dotfiles doctor"
