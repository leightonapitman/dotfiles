-- Canonical capability registry, valid adapters per OS, and profile presets.
-- Single source of truth consumed by the `dotfiles` CLI and docs.

local M = {}

M.ORDER = {
  "terminal",
  "editor",
  "vcs",
  "shell",
  "notes",
  "launcher",
  "secrets",
  "keymap",
  "wm",
  "system",
  "packages",
}

M.VALID_MODES = {
  managed = true,
  external = true,
  disabled = true,
}

M.VALID_PROFILES = {
  personal = true,
  work = true,
}

M.VALID_OS = {
  macos = true,
  linux = true,
  windows = true,
}

-- Allowed adapters per capability and OS ("none" is always valid when disabled).
M.ADAPTERS = {
  terminal = { macos = { "rex", "wezterm", "none" }, linux = { "rex", "wezterm", "none" }, windows = { "wezterm", "none" } },
  editor   = { macos = { "neovim", "none" }, linux = { "neovim", "none" }, windows = { "neovim", "none" } },
  vcs      = { macos = { "jj", "none" }, linux = { "jj", "none" }, windows = { "jj", "none" } },
  shell    = { macos = { "zsh", "none" }, linux = { "zsh", "none" }, windows = { "powershell", "zsh", "none" } },
  notes    = { macos = { "obsidian", "markdown-dir", "none" }, linux = { "obsidian", "markdown-dir", "none" }, windows = { "obsidian", "markdown-dir", "none" } },
  launcher = { macos = { "alfred", "spotlight", "none" }, linux = { "rofi", "vicinae", "none" }, windows = { "flow-launcher", "none" } },
  secrets  = { macos = { "bitwarden", "1password", "none" }, linux = { "bitwarden", "1password", "none" }, windows = { "bitwarden", "1password", "none" } },
  keymap   = { macos = { "kanata", "none" }, linux = { "kanata", "none" }, windows = { "kanata", "none" } },
  wm       = { macos = { "hammerspoon", "none" }, linux = { "i3", "hyprland", "none" }, windows = { "glazewm", "none" } },
  system   = { macos = { "macos-defaults", "none" }, linux = { "none" }, windows = { "none" } },
  packages = { macos = { "homebrew", "none" }, linux = { "homebrew", "apt", "none" }, windows = { "winget", "scoop", "none" } },
}

-- Default capability matrix for macOS profiles.
M.PRESETS = {
  personal = {
    terminal = { adapter = "rex",            mode = "managed" },
    editor   = { adapter = "neovim",         mode = "managed" },
    vcs      = { adapter = "jj",             mode = "managed" },
    shell    = { adapter = "zsh",            mode = "managed" },
    notes    = { adapter = "obsidian",       mode = "managed" },
    launcher = { adapter = "alfred",         mode = "managed" },
    secrets  = { adapter = "bitwarden",      mode = "managed" },
    keymap   = { adapter = "kanata",         mode = "managed" },
    wm       = { adapter = "hammerspoon",    mode = "managed" },
    system   = { adapter = "macos-defaults", mode = "managed" },
    packages = { adapter = "homebrew",       mode = "managed" },
  },
  work = {
    terminal = { adapter = "rex",            mode = "managed" },
    editor   = { adapter = "neovim",         mode = "managed" },
    vcs      = { adapter = "jj",             mode = "managed" },
    shell    = { adapter = "zsh",            mode = "managed" },
    notes    = { adapter = "markdown-dir",   mode = "managed" },
    launcher = { adapter = "none",           mode = "disabled" },
    secrets  = { adapter = "1password",      mode = "external", opts = { account = "work" } },
    keymap   = { adapter = "kanata",         mode = "managed" },
    wm       = { adapter = "hammerspoon",    mode = "managed" },
    system   = { adapter = "macos-defaults", mode = "managed" },
    packages = { adapter = "homebrew",       mode = "external" },
  },
}

local function shallow_copy(t)
  local out = {}
  for k, v in pairs(t) do
    if type(v) == "table" then
      out[k] = shallow_copy(v)
    else
      out[k] = v
    end
  end
  return out
end

local function list_contains(list, target)
  for _, v in ipairs(list or {}) do
    if v == target then
      return true
    end
  end
  return false
end

--- Validate and resolve a MachineConfig table against profile presets.
--- Returns resolved_config, nil OR nil, { code = ..., message = ... }.
function M.resolve(cfg)
  if type(cfg) ~= "table" then
    return nil, { code = "ERR_MACHINE_CONFIG_INVALID", message = "machine.lua must return a Lua table" }
  end

  local profile = cfg.profile or "personal"
  if not M.VALID_PROFILES[profile] then
    return nil, {
      code = "ERR_MACHINE_CONFIG_INVALID",
      message = string.format("Unknown profile %q (expected 'personal' or 'work')", tostring(profile)),
    }
  end

  local os_name = cfg.os or "macos"
  if not M.VALID_OS[os_name] then
    return nil, {
      code = "ERR_MACHINE_CONFIG_INVALID",
      message = string.format("Unknown os %q (expected 'macos', 'linux', or 'windows')", tostring(os_name)),
    }
  end

  local resolved_caps = shallow_copy(M.PRESETS[profile])
  local overrides = cfg.capabilities or {}
  if type(overrides) ~= "table" then
    return nil, { code = "ERR_MACHINE_CONFIG_INVALID", message = "capabilities must be a table" }
  end

  for cap, override in pairs(overrides) do
    if not M.ADAPTERS[cap] then
      return nil, {
        code = "ERR_ADAPTER_UNKNOWN",
        message = string.format("Unknown capability %q", tostring(cap)),
      }
    end
    if type(override) ~= "table" then
      return nil, {
        code = "ERR_MACHINE_CONFIG_INVALID",
        message = string.format("Capability %q config must be a table", cap),
      }
    end
    local merged = resolved_caps[cap] or {}
    if override.adapter ~= nil then merged.adapter = override.adapter end
    if override.mode ~= nil then merged.mode = override.mode end
    if override.opts ~= nil then merged.opts = shallow_copy(override.opts) end
    if merged.adapter == "none" and override.mode == nil then
      merged.mode = "disabled"
    end
    resolved_caps[cap] = merged
  end

  -- Validate every resolved capability.
  for _, cap in ipairs(M.ORDER) do
    local entry = resolved_caps[cap]
    if not M.VALID_MODES[entry.mode] then
      return nil, {
        code = "ERR_MACHINE_CONFIG_INVALID",
        message = string.format("Capability %q has invalid mode %q", cap, tostring(entry.mode)),
      }
    end
    local valid_adapters = M.ADAPTERS[cap][os_name]
    if not list_contains(valid_adapters, entry.adapter) then
      return nil, {
        code = "ERR_ADAPTER_UNKNOWN",
        message = string.format(
          "Capability %q adapter %q is not valid for os=%q (valid: %s)",
          cap,
          tostring(entry.adapter),
          os_name,
          table.concat(valid_adapters or {}, ", ")
        ),
      }
    end
  end

  return {
    profile = profile,
    os = os_name,
    theme = cfg.theme or "tokyonight",
    obsidian_vault = cfg.obsidian_vault,
    capabilities = resolved_caps,
  }, nil
end

return M
