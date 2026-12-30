# Alfred Thin Adapter (`launcher` capability, macOS Personal)

Alfred 6 acts strictly as a **trigger and input UI** on macOS. All workflow logic lives in portable scripts under `scripts/` (symlinked into `~/.local/bin/` by `bootstrap.sh`).

## `#` Custom Action Convention

All custom dotfiles actions share a `#` keyword prefix so they never collide with apps or built-in Alfred keywords — typing `#` in Alfred shows every custom action at a glance:

| Keyword | Input Examples | Backing CLI |
| :--- | :--- | :--- |
| `#timer` | `#timer 15`, `#timer 1.5 tea`, `#timer 15:30 pasta`, `#timer 5:30:30` | `~/.local/bin/timer` (+ Hammerspoon 2 menu bar) |
| `#todo` | `#todo` (view/complete), `#todo buy coffee` (add) | `~/.local/bin/todo` (Obsidian `Todos.md`) |
| `#note` | `#note quick thought` | `~/.local/bin/note` (Obsidian Daily note) |

## Wiring the Unified `Dotfiles Actions` Workflow in Alfred 6

Create one workflow (**Alfred Preferences -> Workflows -> + -> Blank Workflow**, e.g. `Dotfiles Actions`), then wire the three triggers below. For every script node, set **Language: `/bin/bash`** and **with input as argv**.

> **Icons:** Use icons from the **FlatIcon "Startup | Color fill"** icon pack by **Hasymi** for the workflow and individual trigger nodes so everything shares a consistent look in Alfred.

### 1. `#timer` (Countdown Timer)
1. Add a **Script Filter** input:
   - Keyword: `#timer` · **with space** · **Argument Optional**
   - Placeholder Title: `Start Timer`
   - Placeholder Subtext: `e.g. 15, 1.5 tea, 15:30 pasta, or 5:30:30`
   - "Please Wait" Subtext: `Parsing timer…`
   - Script: `"$HOME/Dev/Projects/dotfiles/adapters/macos/alfred/timer-filter.sh" "$1"`
2. Connect to a **Run Script** action:
   - Script: `"$HOME/Dev/Projects/dotfiles/adapters/macos/alfred/timer-run.sh" "$1"`
3. Connect to a **Post Notification** output (*Outputs -> Post Notification*):
   - Title: `Timer`
   - Text: `{query}`
   - Check **Only show if the input has content** (leave *Last path component* and *Remove extension* unchecked).

### 2. `#todo` (Obsidian To-Do List)
1. Add a **Script Filter** input:
   - Keyword: `#todo` · **with space** · **Argument Optional**
   - Placeholder Title: `To-Do List`
   - Placeholder Subtext: `View open tasks or type to add a new todo`
   - "Please Wait" Subtext: `Loading todos…`
   - Script: `"$HOME/Dev/Projects/dotfiles/adapters/macos/alfred/todo-filter.sh" "$1"`
2. Connect to a **Run Script** action:
   - Script: `"$HOME/Dev/Projects/dotfiles/adapters/macos/alfred/todo-run.sh" "$1"`
   - Inside Alfred's results list: **Enter** marks a task done (or adds a new task when typing), **⌘Enter** opens `Todos.md` in Obsidian, **⌥Enter** deletes a task.
3. Connect to a **Post Notification** output (*Outputs -> Post Notification*):
   - Title: `To-Do`
   - Text: `{query}`
   - Check **Only show if the input has content** (prevents blank banners when opening Obsidian; leave *Last path component* and *Remove extension* unchecked).

### 3. `#note` (Quick Note)
1. Add a **Keyword** input (`#note`, **with space**, **Argument Required**) and/or a **Hotkey** trigger:
   - Title: `Quick Note`
   - Subtext: `Append a timestamped bullet to today's Obsidian daily note`
2. Connect to a **Run Script** action:
   - Script: `"$HOME/Dev/Projects/dotfiles/adapters/macos/alfred/quick-note-script.sh" "$1"`
3. *(Optional)* Connect to a **Post Notification** output displaying `{query}`.

> On work profiles where `launcher.mode = "disabled"`, Alfred is skipped automatically and Hammerspoon 2 (`Ctrl+Alt+Cmd+Space`) provides the same quick-note capture calling `~/.local/bin/note`.
