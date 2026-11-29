-- Declarative macOS system preferences (`system` capability).
-- Single source of truth consumed by BOTH `scripts/apply-macos-defaults`
-- and `cli/probes/macos_defaults.lua` (drift detection + `dotfiles doctor --fix`).
--
-- Schema: docs/ARCHITECTURE.md §3.4 (MacOSDefault)

return {
  -- Keyboard repeat & letter-hold behavior
  {
    id = "macos.press_and_hold",
    domain = "NSGlobalDomain",
    key = "ApplePressAndHoldEnabled",
    type = "bool",
    value = false,
    description = "Repeat letters when holding down keys instead of accent popup",
  },
  {
    id = "macos.key_repeat",
    domain = "NSGlobalDomain",
    key = "KeyRepeat",
    type = "int",
    value = 2,
    description = "Fast key repeat rate (lower = faster; 2 is faster than System Settings slider)",
  },
  {
    id = "macos.initial_key_repeat",
    domain = "NSGlobalDomain",
    key = "InitialKeyRepeat",
    type = "int",
    value = 15,
    description = "Short delay before key repeat starts (lower = shorter delay)",
  },

  -- Cursor / trackpad speed
  {
    id = "macos.trackpad_speed",
    domain = "NSGlobalDomain",
    key = "com.apple.trackpad.scaling",
    type = "float",
    value = 2.5,
    description = "Faster trackpad cursor tracking speed",
  },

  -- Finder ergonomics
  {
    id = "macos.finder_show_extensions",
    domain = "NSGlobalDomain",
    key = "AppleShowAllExtensions",
    type = "bool",
    value = true,
    restart_app = "Finder",
    description = "Show all filename extensions in Finder",
  },
  {
    id = "macos.finder_show_hidden",
    domain = "com.apple.finder",
    key = "AppleShowAllFiles",
    type = "bool",
    value = true,
    restart_app = "Finder",
    description = "Show hidden dotfiles in Finder",
  },

  -- Dock & Mission Control responsiveness
  {
    id = "macos.dock_autohide",
    domain = "com.apple.dock",
    key = "autohide",
    type = "bool",
    value = true,
    restart_app = "Dock",
    description = "Auto-hide the macOS Dock",
  },
  {
    id = "macos.dock_autohide_delay",
    domain = "com.apple.dock",
    key = "autohide-delay",
    type = "float",
    value = 0.0,
    restart_app = "Dock",
    description = "Remove Dock auto-hide hover delay",
  },
  {
    id = "macos.dock_expose_duration",
    domain = "com.apple.dock",
    key = "expose-animation-duration",
    type = "float",
    value = 0.1,
    restart_app = "Dock",
    description = "Speed up Mission Control animations",
  },
}
