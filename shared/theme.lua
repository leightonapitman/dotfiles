-- Shared theme loader (single source of truth for Lua & rendered tools).
-- Consumers (Neovim, Rex, Hammerspoon, dotfiles CLI) can `require("theme")`.

local M = {}

local function get_shared_dir()
  local info = debug.getinfo(1, "S")
  local src = info and info.source or ""
  if src:sub(1, 1) == "@" then
    local path = src:sub(2)
    return path:match("^(.*)/[^/]+$")
  end
  local dotfiles_dir = os.getenv("DOTFILES_DIR")
  if dotfiles_dir and dotfiles_dir ~= "" then
    return dotfiles_dir .. "/shared"
  end
  return "."
end

--- Returns the table from ~/.config/dotfiles/machine.lua, or {} when it is missing or invalid.
function M.machine_config()
  local home = os.getenv("HOME") or ""
  local cfg_path = os.getenv("DOTFILES_MACHINE_CONFIG") or (home .. "/.config/dotfiles/machine.lua")
  local f = io.open(cfg_path, "r")
  if not f then
    return {}
  end
  f:close()
  local ok, chunk = pcall(loadfile, cfg_path)
  if not ok or not chunk then
    return {}
  end
  local ran, tbl = pcall(chunk)
  if ran and type(tbl) == "table" then
    return tbl
  end
  return {}
end

--- Load a named theme from shared/themes/<name>.lua.
function M.load(name)
  local machine_theme = M.machine_config().theme
  if type(machine_theme) ~= "string" then
    machine_theme = nil
  end
  local theme_name = name or os.getenv("DOTFILES_THEME") or machine_theme or "tokyonight"
  local shared_dir = get_shared_dir()
  local path = string.format("%s/themes/%s.lua", shared_dir, theme_name)
  local chunk, err = loadfile(path)
  if not chunk then
    return nil, string.format("Theme %q not found at %s (%s)", theme_name, path, tostring(err))
  end
  local ok, tokens = pcall(chunk)
  if not ok or type(tokens) ~= "table" then
    return nil, string.format("Failed to load theme %q: %s", theme_name, tostring(tokens))
  end
  return tokens, nil
end

--- Convenience: returns active theme tokens directly (falls back to error if invalid).
function M.active()
  local tokens, err = M.load()
  if not tokens then
    error(err)
  end
  return tokens
end

return M
