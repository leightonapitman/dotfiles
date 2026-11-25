-- Rex terminal workspace Lua configuration (~/.config/rex/init.lua).
-- Reload after edits with: `rex config reload`
--
-- Note: Rex imports color themes via Settings -> Themes -> Import Theme.
-- Generate an importable Ghostty-format theme directly from shared/theme.lua:
--   theme-export ghostty > ~/.config/rex/theme.ghostty

local dotfiles_dir = os.getenv("DOTFILES_DIR")
if dotfiles_dir and dotfiles_dir ~= "" then
  package.path = dotfiles_dir .. "/shared/?.lua;" .. package.path
end

-- Shared design tokens available to custom Rex Lua actions/hooks.
local ok_theme, theme_mod = pcall(require, "theme")
local theme = ok_theme and select(1, theme_mod.load()) or nil

-- Untracked machine-local Rex overrides (~/.config/rex/local.lua)
pcall(require, "local")

return {
  theme = theme,
}
