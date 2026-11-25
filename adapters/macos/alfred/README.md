# Alfred Thin Adapter (`launcher` capability — macOS Personal)

Alfred acts strictly as a **trigger & input UI** on macOS. All workflow logic lives in portable scripts under `scripts/` (linked to `~/.local/bin/`).

## Wiring Quick Note in Alfred

1. Open **Alfred Preferences → Workflows → + → Blank Workflow** (e.g., `Dotfiles Quick Note`).
2. Add a **Keyword** input (`n`, Argument Required) and/or a **Hotkey** trigger.
3. Connect it to a **Run Script** action:
   - Language: `/bin/bash`
   - Input: `with input as argv`
   - Script:
     ```bash
     /Users/leightonpitman/Dev/Projects/dotfiles/adapters/macos/alfred/quick-note-script.sh "$1"
     ```
4. Optionally connect a **Post Notification** output displaying `{query}` ("Appended to ...").

> On work profiles where `launcher.mode = "disabled"`, Alfred is skipped automatically and Hammerspoon (`Ctrl+Alt+Cmd+Space`) provides the exact same quick-note capture calling `~/.local/bin/note`.
