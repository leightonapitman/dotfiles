-- Declarative macOS defaults drift probe (`system` capability).
-- Compares live `defaults read` values against adapters/macos/defaults.lua
-- and provides exact `auto_fixable` remediation commands.

local runner = require("runner")

local M = {}

M.capability = "system"

local function normalize_actual(raw, expected_type)
  local trimmed = tostring(raw or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if expected_type == "bool" then
    if trimmed == "1" or trimmed == "true" or trimmed == "YES" then
      return true
    elseif trimmed == "0" or trimmed == "false" or trimmed == "NO" then
      return false
    end
    return trimmed
  elseif expected_type == "int" or expected_type == "float" then
    return tonumber(trimmed) or trimmed
  end
  return trimmed
end

local function values_match(expected, actual, expected_type)
  if expected_type == "float" and type(expected) == "number" and type(actual) == "number" then
    return math.abs(expected - actual) < 0.001
  end
  return expected == actual
end

local function build_fix_cmd(item)
  local flag = "-" .. item.type
  local val = item.value
  if item.type == "bool" then
    val = val and "true" or "false"
  end
  local cmd = string.format(
    "defaults write %s %s %s %s",
    runner.quote(item.domain),
    runner.quote(item.key),
    flag,
    runner.quote(tostring(val))
  )
  if item.restart_app then
    cmd = cmd .. " && killall " .. runner.quote(item.restart_app) .. " 2>/dev/null || true"
  end
  return cmd
end

function M.run(ctx)
  local findings = {}
  if ctx.machine.os ~= "macos" then
    return findings
  end

  local defaults_path = ctx.dotfiles_dir .. "/adapters/macos/defaults.lua"
  local ok, items = pcall(dofile, defaults_path)
  if not ok or type(items) ~= "table" then
    table.insert(findings, {
      id = "macos.defaults.load",
      capability = "system",
      status = "fail",
      summary = "Failed to load adapters/macos/defaults.lua: " .. tostring(items),
      auto_fixable = false,
    })
    return findings
  end

  local sys_cfg = ctx.machine.capabilities.system or {}
  local is_external = (sys_cfg.mode == "external")

  for _, item in ipairs(items) do
    local res = runner.exec(
      string.format("defaults read %s %s", runner.quote(item.domain), runner.quote(item.key))
    )

    if not res.ok then
      table.insert(findings, {
        id = item.id,
        capability = "system",
        status = "warn",
        summary = item.key .. " is not set (" .. item.description .. ")",
        expected = item.value,
        actual = "(unset)",
        cause = "macOS default has not been applied yet",
        hint = "Run `dotfiles doctor --fix` or `scripts/apply-macos-defaults`",
        fix_cmd = build_fix_cmd(item),
        auto_fixable = not is_external,
      })
    else
      local actual = normalize_actual(res.output, item.type)
      if values_match(item.value, actual, item.type) then
        table.insert(findings, {
          id = item.id,
          capability = "system",
          status = "ok",
          summary = string.format("%s = %s", item.key, tostring(actual)),
          auto_fixable = false,
        })
      else
        table.insert(findings, {
          id = item.id,
          capability = "system",
          status = "warn",
          summary = item.key .. " drifted from configured value",
          expected = item.value,
          actual = actual,
          cause = "macOS update, System Settings change, or MDM policy reset " .. item.key,
          hint = "Run `dotfiles doctor --fix` to restore " .. item.key,
          fix_cmd = build_fix_cmd(item),
          auto_fixable = not is_external,
        })
      end
    end
  end

  return findings
end

return M
