#!/usr/bin/env bash
# Thin Alfred Run Script action wrapper.
# Point an Alfred Keyword (e.g. `n`) or Hotkey -> Run Script (`/bin/bash`, with input as argv)
# directly to this script so zero workflow logic lives inside Alfred's plist.

export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
exec "$HOME/.local/bin/note" "$@"
