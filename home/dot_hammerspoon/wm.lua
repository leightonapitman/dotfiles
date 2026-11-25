-- Window management (`wm` capability) in Lua for macOS via Hammerspoon.
-- Uses Ctrl + Alt + Cmd as the window-management chord.

local M = {}

local MOD = { "ctrl", "alt", "cmd" }

local function move_focused(unit)
  local win = hs.window.focusedWindow()
  if not win then
    return
  end
  win:moveToUnit(unit)
end

local function move_to_next_screen()
  local win = hs.window.focusedWindow()
  if not win then
    return
  end
  local next_screen = win:screen():next()
  win:moveToScreen(next_screen, false, true)
end

function M.setup()
  -- Halves (Vim-style h/j/k/l)
  hs.hotkey.bind(MOD, "h", function() move_focused(hs.layout.left50) end)
  hs.hotkey.bind(MOD, "l", function() move_focused(hs.layout.right50) end)
  hs.hotkey.bind(MOD, "k", function() move_focused({ x = 0, y = 0, w = 1, h = 0.5 }) end)
  hs.hotkey.bind(MOD, "j", function() move_focused({ x = 0, y = 0.5, w = 1, h = 0.5 }) end)

  -- Maximize & centered focus layout
  hs.hotkey.bind(MOD, "m", function() move_focused(hs.layout.maximized) end)
  hs.hotkey.bind(MOD, "c", function() move_focused({ x = 0.125, y = 0.08, w = 0.75, h = 0.84 }) end)

  -- Multi-monitor movement
  hs.hotkey.bind(MOD, "n", move_to_next_screen)
end

return M
