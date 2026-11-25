# Hand-crafted native Zsh prompt: JJ-first, Git fallback, styled from shared/theme.lua.

setopt PROMPT_SUBST

# Fast ancestor check in pure Zsh so we never spawn jj/git outside a repo.
_prompt_find_up() {
  local target="$1"
  local dir="$PWD"
  while [[ -n "$dir" ]]; do
    if [[ -d "$dir/$target" ]]; then
      return 0
    fi
    [[ "$dir" == "/" ]] && return 1
    dir="${dir:h}"
  done
  return 1
}

_prompt_vcs_segment() {
  local accent="${THEME_COLOR_ACCENT_ALT:-#bb9af7}"
  local warn="${THEME_COLOR_WARN:-#e0af68}"
  local err="${THEME_COLOR_ERR:-#f7768e}"
  local muted="${THEME_COLOR_MUTED:-#565f89}"

  # 1. JJ-first (if inside a .jj repo and jj is available)
  if (( $+commands[jj] )) && _prompt_find_up ".jj"; then
    local info
    info="$(jj --no-pager --ignore-working-copy log -r @ --no-graph \
      -T 'change_id.shortest(4) ++ "|" ++ bookmarks.join(",") ++ "|" ++ if(conflict, "!", "") ++ "|" ++ if(empty, "", "*")' \
      2>/dev/null)"
    if [[ -n "$info" ]]; then
      local cid bms conflict dirty
      IFS='|' read -r cid bms conflict dirty <<< "$info"
      local out="%F{${muted}}jj:%f%F{${accent}}${cid}%f"
      [[ -n "$bms" ]] && out+=" %F{${THEME_COLOR_INFO:-#7dcfff}}(${bms})%f"
      [[ -n "$dirty" ]] && out+="%F{${warn}}*%f"
      [[ -n "$conflict" ]] && out+="%F{${err}}!%f"
      printf ' %s' "$out"
      return
    fi
  fi

  # 2. Git fallback (only when not in a JJ repo)
  if (( $+commands[git] )) && _prompt_find_up ".git"; then
    local branch
    branch="$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)"
    if [[ -n "$branch" ]]; then
      printf ' %%F{%s}git:%%f%%F{%s}%s%%f' "$muted" "$accent" "$branch"
    fi
  fi
}

_prompt_precmd() {
  local last_status=$?
  local c_dir="${THEME_COLOR_ACCENT:-#7aa2f7}"
  local c_ok="${THEME_COLOR_OK:-#9ece6a}"
  local c_err="${THEME_COLOR_ERR:-#f7768e}"
  local c_muted="${THEME_COLOR_MUTED:-#565f89}"

  local vcs="$(_prompt_vcs_segment)"
  local glyph_color="$c_ok"
  (( last_status != 0 )) && glyph_color="$c_err"

  local profile_tag=""
  if [[ "${DOTFILES_PROFILE:-personal}" == "work" ]]; then
    profile_tag="%F{${c_muted}}[work]%f "
  fi

  PROMPT="${profile_tag}%F{${c_dir}}%~%f${vcs}"$'\n'"%F{${glyph_color}}❯%f "
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd _prompt_precmd
