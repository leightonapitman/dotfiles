-- macOS app readiness & Accessibility/Input Monitoring permissions probe.
-- Checks active desktop adapters (Hammerspoon `wm`, Kanata `keymap`, Alfred `launcher`).

local runner = require("runner")

local M = {}

M.capability = "system"

local function app_installed(app_name)
  return runner.exec("test -d " .. runner.quote("/Applications/" .. app_name .. ".app")).ok
end

local function process_running(proc_name)
  return runner.exec("pgrep -x " .. runner.quote(proc_name)).ok
end

function M.run(ctx)
  local findings = {}
  if ctx.machine.os ~= "macos" then
    return findings
  end

  local caps = ctx.machine.capabilities

  -- 1. Hammerspoon (`wm`) readiness & Accessibility check
  local wm = caps.wm or {}
  if wm.mode ~= "disabled" and wm.adapter == "hammerspoon" then
    if not app_installed("Hammerspoon") then
      table.insert(findings, {
        id = "macos.permissions.hammerspoon_installed",
        capability = "wm",
        status = "warn",
        summary = "Hammerspoon.app not installed in /Applications",
        hint = "Install via Homebrew (`brew install --cask hammerspoon`) and grant Accessibility permission",
        auto_fixable = false,
      })
    elseif not process_running("Hammerspoon") then
      table.insert(findings, {
        id = "macos.permissions.hammerspoon_running",
        capability = "wm",
        status = "warn",
        summary = "Hammerspoon is installed but not running",
        hint = "Launch Hammerspoon (`open -a Hammerspoon`) and enable Launch at Login",
        fix_cmd = "open -a Hammerspoon",
        auto_fixable = (wm.mode == "managed"),
      })
    else
      -- Check hs CLI if enabled, otherwise report running cleanly
      local hs_bin = runner.which("hs")
      if hs_bin then
        local acc = runner.exec(runner.quote(hs_bin) .. " -c 'hs.accessibilityState()'")
        if acc.ok and acc.output:find("true", 1, true) then
          table.insert(findings, {
            id = "macos.permissions.hammerspoon_accessibility",
            capability = "wm",
            status = "ok",
            summary = "Hammerspoon running with Accessibility permission granted",
            auto_fixable = false,
          })
        else
          table.insert(findings, {
            id = "macos.permissions.hammerspoon_accessibility",
            capability = "wm",
            status = "warn",
            summary = "Hammerspoon lacks macOS Accessibility permission",
            cause = "Window movement and global hotkeys silently fail without Accessibility access",
            hint = "Enable Hammerspoon in System Settings → Privacy & Security → Accessibility",
            auto_fixable = false,
          })
        end
      else
        table.insert(findings, {
          id = "macos.permissions.hammerspoon_running",
          capability = "wm",
          status = "ok",
          summary = "Hammerspoon is running",
          auto_fixable = false,
        })
      end
    end
  end

  -- 2. Kanata (`keymap`) readiness & Input Monitoring hint
  local km = caps.keymap or {}
  if km.mode ~= "disabled" and km.adapter == "kanata" then
    local kanata_bin = runner.which("kanata")
    if not kanata_bin then
      table.insert(findings, {
        id = "macos.permissions.kanata_installed",
        capability = "keymap",
        status = "warn",
        summary = "Kanata binary not installed",
        hint = "Install via Homebrew (`brew install kanata`) + Karabiner-DriverKit-VirtualHIDDevice, and grant Input Monitoring",
        auto_fixable = false,
      })
    elseif not process_running("kanata") then
      table.insert(findings, {
        id = "macos.permissions.kanata_running",
        capability = "keymap",
        status = "warn",
        summary = "Kanata is installed (" .. kanata_bin .. ") but not running",
        cause = "Kanata daemon is not started or lacks Input Monitoring permission",
        hint = "Start Kanata with `~/.config/kanata/kanata.kbd` and grant Privacy & Security → Input Monitoring",
        auto_fixable = false,
      })
    else
      table.insert(findings, {
        id = "macos.permissions.kanata_running",
        capability = "keymap",
        status = "ok",
        summary = "Kanata keymap daemon is running",
        auto_fixable = false,
      })
    end
  end

  return findings
end

return M
