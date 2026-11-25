-- Syncs LazyVim's active colorscheme with ~/.config/dotfiles/machine.lua -> shared/theme.lua.

local function active_colorscheme()
  local ok, theme_mod = pcall(require, "theme")
  if ok then
    local tokens = select(1, theme_mod.load())
    if tokens and tokens.nvim_colorscheme then
      return tokens.nvim_colorscheme
    end
  end
  return "tokyonight-night"
end

return {
  {
    "folke/tokyonight.nvim",
    opts = { style = "night" },
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = active_colorscheme(),
    },
  },
}
