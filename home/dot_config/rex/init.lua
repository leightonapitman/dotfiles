-- Rex 1.0.0 terminal workspace Lua configuration (~/.config/rex/init.lua).
-- Keybindings mirror Herdr's default Ctrl+b prefix workflow.
-- Validate & reload after edits:
--   rex config check
--   rex config reload

local prefix = "ctrl+b"

local function bind_prefix(key, action, opts)
  if opts then
    rex.bind(prefix .. ">" .. key, action, opts)
  else
    rex.bind(prefix .. ">" .. key, action)
  end
end

if rex and rex.bind then
  -- Pass literal Ctrl+b to the shell when pressed twice
  bind_prefix("ctrl+b", "pane.send_key", { key = "ctrl+b" })

  -- Pane splits (matches Herdr: v = vertical/right, - = horizontal/down)
  bind_prefix("v", "pane.split", { direction = "right" })
  bind_prefix("-", "pane.split", { direction = "down" })

  -- Pane focus (Vim h/j/k/l)
  bind_prefix("h", "pane.focus", { direction = "left" })
  bind_prefix("j", "pane.focus", { direction = "down" })
  bind_prefix("k", "pane.focus", { direction = "up" })
  bind_prefix("l", "pane.focus", { direction = "right" })

  -- Pane lifecycle, rename & zoom
  bind_prefix("x", "pane.close")
  bind_prefix("z", "pane.zoom")
  bind_prefix("shift+p", "pane.rename")

  -- Tabs (matches Herdr: c = new, shift+x = close, shift+t = rename, n/p = next/prev, 1..9 = goto)
  bind_prefix("c", "client.tab.new")
  bind_prefix("shift+x", "client.tab.close")
  bind_prefix("shift+t", "client.tab.rename")
  bind_prefix("n", "client.tab.next")
  bind_prefix("p", "client.tab.previous")
  for i = 1, 9 do
    bind_prefix(tostring(i), "client.tab.goto", { index = i })
  end

  -- Sessions, sidebar, settings & config reload (matches Herdr defaults)
  bind_prefix("w", "session.switch")
  bind_prefix("b", "client.sidebar.toggle")
  bind_prefix("s", "client.settings")
  bind_prefix("shift+r", "client.config.reload")
end
