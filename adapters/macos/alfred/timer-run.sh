#!/usr/bin/env bash
# Thin Alfred Run Script wrapper for `#timer`.
# Connect `#timer` Script Filter -> Run Script (`/bin/bash`, with input as argv).

export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
exec "$HOME/.local/bin/timer" "$@"
