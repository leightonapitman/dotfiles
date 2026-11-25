-- Hammerspoon entry point (macOS `wm` & hotkey automation adapter).
-- Untracked machine/company overrides belong in ~/.hammerspoon/local.lua.

hs.window.animationDuration = 0

-- Make shared/theme.lua requireable directly from Hammerspoon.
local dotfiles_dir = os.getenv("DOTFILES_DIR") or (os.getenv("HOME") .. "/Dev/Projects/dotfiles")
package.path = dotfiles_dir .. "/shared/?.lua;" .. package.path

local ok_theme, theme_mod = pcall(require, "theme")
local tokens = ok_theme and select(1, theme_mod.load()) or nil

if tokens and tokens.colors then
  hs.alert.defaultStyle.fillColor = { hex = tokens.colors.bg_float, alpha = 0.94 }
  hs.alert.defaultStyle.strokeColor = { hex = tokens.colors.accent, alpha = 0.9 }
  hs.alert.defaultStyle.textColor = { hex = tokens.colors.fg, alpha = 1.0 }
  hs.alert.defaultStyle.textFont = tokens.font.family
  hs.alert.defaultStyle.textSize = 15
  hs.alert.defaultStyle.radius = 8
end

local wm = require("wm")
local hotkeys = require("hotkeys")

wm.setup()
hotkeys.setup()

-- Optional machine-local overrides (untracked by dotfiles)
pcall(require, "local")

hs.alert.show("Hammerspoon loaded")
