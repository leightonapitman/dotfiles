# Lightweight hand-crafted command-line syntax highlighting (zero external plugins).
# Colors the active command word green (THEME_COLOR_OK) if valid, red (THEME_COLOR_ERR) if invalid.

autoload -Uz add-zle-hook-widget

_zsh_cmd_highlight() {
  # Remove only our previous highlight entry (preserves visual selection / search highlights).
  region_highlight=(${region_highlight:#*memo=cmdhl})

  local buf="$BUFFER"
  [[ -z "$buf" ]] && return

  local len=${#buf}
  local idx=1
  local tok start end

  # Skip leading whitespace and inline env assignments (e.g. FOO=bar cmd ...)
  while (( idx <= len )); do
    while (( idx <= len )) && [[ "${buf[idx]}" == [[:space:]] ]]; do
      (( idx++ ))
    done
    (( idx > len )) && return

    start=$(( idx - 1 ))
    while (( idx <= len )) && [[ "${buf[idx]}" != [[:space:]] ]]; do
      (( idx++ ))
    done
    end=$(( idx - 1 ))
    tok="${buf[start+1,end]}"

    # If token looks like VAR=value, keep scanning for the actual command word.
    if [[ "$tok" =~ '^[A-Za-z_][A-Za-z0-9_]*=' ]]; then
      continue
    fi
    break
  done

  [[ -z "$tok" ]] && return

  local c_ok="${THEME_COLOR_OK:-#9ece6a}"
  local c_err="${THEME_COLOR_ERR:-#f7768e}"

  # Valid if builtin/alias/function/command on PATH, or executable file path
  if whence -w -- "$tok" >/dev/null 2>&1 || [[ -x "$tok" && ! -d "$tok" ]]; then
    region_highlight+=("${start} ${end} fg=${c_ok},memo=cmdhl")
  else
    region_highlight+=("${start} ${end} fg=${c_err},memo=cmdhl")
  fi
}

add-zle-hook-widget line-pre-redraw _zsh_cmd_highlight
