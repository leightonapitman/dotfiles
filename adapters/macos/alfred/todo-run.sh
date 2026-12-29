#!/usr/bin/env bash
# Thin Alfred Run Script wrapper for `#todo`.
# Connect `#todo` Script Filter -> Run Script (`/bin/bash`, with input as argv).

export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
exec "$HOME/.local/bin/todo" --alfred-run "$@"
