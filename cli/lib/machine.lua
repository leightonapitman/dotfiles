-- Loads ~/.config/dotfiles/machine.lua (or $DOTFILES_MACHINE_CONFIG) and resolves it
-- against the profile presets in shared/capabilities.lua.

local capabilities = require("capabilities")

local M = {}

function M.path()
  local env_path = os.getenv("DOTFILES_MACHINE_CONFIG")
  if env_path and env_path ~= "" then
    return env_path
  end
  return (os.getenv("HOME") or "") .. "/.config/dotfiles/machine.lua"
end

--- Returns resolved_config, nil OR nil, { code = ..., message = ... }.
function M.load()
  local path = M.path()
  local f = io.open(path, "r")
  if not f then
    return nil, {
      code = "ERR_MACHINE_CONFIG_MISSING",
      message = string.format(
        "%s not found. Create it with: cp \"$DOTFILES_DIR/home/dot_config/dotfiles/machine.lua.example\" %q",
        path,
        path
      ),
    }
  end
  f:close()

  local chunk, load_err = loadfile(path)
  if not chunk then
    return nil, { code = "ERR_MACHINE_CONFIG_INVALID", message = tostring(load_err) }
  end
  local ok, tbl = pcall(chunk)
  if not ok then
    return nil, { code = "ERR_MACHINE_CONFIG_INVALID", message = path .. ": " .. tostring(tbl) }
  end

  local cfg, err = capabilities.resolve(tbl)
  if not cfg then
    err.message = path .. ": " .. err.message
    return nil, err
  end
  cfg.config_path = path
  return cfg, nil
end

return M
