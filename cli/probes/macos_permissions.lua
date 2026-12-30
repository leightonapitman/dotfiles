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

  -- 1. Hammerspoon 2 (`wm`) readiness & Accessibility check
  local wm = caps.wm or {}
  if wm.mode ~= "disabled" and wm.adapter == "hammerspoon" then
    local hs_app = app_installed("Hammerspoon 2") and "Hammerspoon 2"
      or (app_installed("Hammerspoon2") and "Hammerspoon2")
      or nil

    if not hs_app then
      table.insert(findings, {
        id = "macos.permissions.hammerspoon_installed",
        capability = "wm",
        status = "warn",
        summary = "Hammerspoon 2 is not installed in /Applications",
        hint = "Install via Homebrew (`brew install --cask hammerspoon/tap/hammerspoon2`) and grant Accessibility permission",
        auto_fixable = false,
      })
    elseif not (process_running("Hammerspoon 2") or process_running("Hammerspoon2")) then
      table.insert(findings, {
        id = "macos.permissions.hammerspoon_running",
        capability = "wm",
        status = "warn",
        summary = hs_app .. " is installed but not running",
        hint = "Launch Hammerspoon 2 (`open -a " .. runner.quote(hs_app) .. "`) and enable Launch at Login",
        fix_cmd = "open -a " .. runner.quote(hs_app),
        auto_fixable = (wm.mode == "managed"),
      })
    else
      -- Check hs2 CLI if enabled (hs2 reads JS from stdin), otherwise report running cleanly
      local hs_bin = runner.which("hs2")
      if hs_bin then
        local acc = runner.exec("printf '%s\\n' 'hs.permissions.checkAccessibility()' | " .. runner.quote(hs_bin))
        if acc.ok and acc.output:find("true", 1, true) then
          table.insert(findings, {
            id = "macos.permissions.hammerspoon_accessibility",
            capability = "wm",
            status = "ok",
            summary = "Hammerspoon 2 running with Accessibility permission granted",
            auto_fixable = false,
          })
        elseif acc.ok and acc.output:find("false", 1, true) then
          table.insert(findings, {
            id = "macos.permissions.hammerspoon_accessibility",
            capability = "wm",
            status = "warn",
            summary = "Hammerspoon 2 lacks macOS Accessibility permission",
            cause = "Window movement and global hotkeys silently fail without Accessibility access",
            hint = "Enable Hammerspoon 2 in System Settings → Privacy & Security → Accessibility",
            auto_fixable = false,
          })
        else
          table.insert(findings, {
            id = "macos.permissions.hammerspoon_accessibility",
            capability = "wm",
            status = "warn",
            summary = "Hammerspoon 2 is running, but Accessibility status could not be queried via hs2",
            cause = acc.output ~= "" and acc.output or "hs2 IPC did not return a boolean result",
            hint = "Ensure `hs.ipc.start()` is active in ~/.config/Hammerspoon2/init.js",
            auto_fixable = false,
          })
        end
      else
        table.insert(findings, {
          id = "macos.permissions.hammerspoon_running",
          capability = "wm",
          status = "ok",
          summary = "Hammerspoon 2 is running",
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
