-- LazyVim entry point.
-- Shared theme tokens live in $DOTFILES_DIR/shared/theme.lua.
-- Untracked machine/company overrides belong in ~/.config/nvim/lua/local.lua.

local dotfiles_dir = os.getenv("DOTFILES_DIR") or (os.getenv("HOME") .. "/Dev/Projects/dotfiles")
package.path = dotfiles_dir .. "/shared/?.lua;" .. package.path

require("config.lazy")

-- Optional machine-local overrides (untracked by dotfiles)
pcall(require, "local")
