-- Global app focus-or-launch hotkeys & quick workflows via Hammerspoon.

local M = {}

local MOD = { "ctrl", "alt", "cmd" }

local function focus_or_launch(app_name)
  return function()
    hs.application.launchOrFocus(app_name)
  end
end

function M.setup()
  -- Reload Hammerspoon config
  hs.hotkey.bind(MOD, "r", function()
    hs.reload()
  end)

  -- Quick app focus/launch
  hs.hotkey.bind(MOD, "t", focus_or_launch("Rex"))
  hs.hotkey.bind(MOD, "o", focus_or_launch("Obsidian"))

  -- Quick-capture note dialog (calls portable ~/.local/bin/note; works even without Alfred!)
  hs.hotkey.bind(MOD, "space", function()
    hs.focus()
    local btn, text = hs.dialog.textPrompt("Quick Note", "Append to today's daily note:", "", "Save", "Cancel")
    if btn == "Save" and text and text ~= "" then
      local note_bin = os.getenv("HOME") .. "/.local/bin/note"
      local task = hs.task.new(note_bin, function(code)
        if code == 0 then
          hs.alert.show("Note saved")
        else
          hs.alert.show("Failed to save note (exit " .. tostring(code) .. ")")
        end
      end, { text })
      task:start()
    end
  end)
end

return M
