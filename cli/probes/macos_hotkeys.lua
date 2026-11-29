-- macOS hotkey collision probe (`launcher` / `system` interference).
-- Detects Spotlight (Cmd+Space, symbolic hotkey ID 64) colliding with Alfred.

local runner = require("runner")

local M = {}

M.capability = "launcher"

function M.run(ctx)
  local findings = {}
  if ctx.machine.os ~= "macos" then
    return findings
  end

  local launcher = ctx.machine.capabilities.launcher or {}
  if launcher.mode == "disabled" or launcher.adapter ~= "alfred" then
    return findings
  end

  -- Inspect com.apple.symbolichotkeys ID 64 (Show Spotlight search, default Cmd+Space).
  local plist = (os.getenv("HOME") or "") .. "/Library/Preferences/com.apple.symbolichotkeys.plist"
  local res = runner.exec(
    string.format("/usr/libexec/PlistBuddy -c 'Print :AppleSymbolicHotKeys:64:enabled' %s", runner.quote(plist))
  )

  if res.ok and res.output:match("true") then
    table.insert(findings, {
      id = "macos.hotkeys.spotlight_collision",
      capability = "launcher",
      status = "warn",
      summary = "macOS Spotlight shortcut (Cmd+Space) is still enabled and may collide with Alfred",
      expected = "Spotlight hotkey disabled (false)",
      actual = "enabled (true)",
      cause = "macOS enables Spotlight on Cmd+Space by default",
      hint = "Disable in System Settings → Keyboard → Keyboard Shortcuts → Spotlight → 'Show Spotlight search'",
      auto_fixable = false,
    })
  else
    table.insert(findings, {
      id = "macos.hotkeys.spotlight_collision",
      capability = "launcher",
      status = "ok",
      summary = "No Spotlight Cmd+Space collision detected for Alfred",
      auto_fixable = false,
    })
  end

  return findings
end

return M
