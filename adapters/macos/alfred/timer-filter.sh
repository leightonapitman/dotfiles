#!/usr/bin/env bash
# Thin Alfred Script Filter wrapper for `#timer`.
# Keyword: `#timer`, Argument Optional, Language: `/bin/bash`, with input as argv.

export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
exec "$HOME/.local/bin/timer" --alfred "${1:-}"
