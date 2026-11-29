# Hand-crafted native Zsh prompt: JJ-first, Git fallback, interlocking rounded pills from shared/theme.lua.
# Uses Nerd Font Powerline rounded caps (U+E0B6 / U+E0B4) + VCS glyphs (nf-md-bird for JJ,  for Git).

setopt PROMPT_SUBST

# Nerd Font Powerline rounded pill caps & VCS symbols (literal UTF-8 so locale never breaks parsing)
# JJ icon: nf-md-bird (U+F15C6). Alternative: nf-fa-dove (U+ED99: ).
_PROMPT_CAP_L=""
_PROMPT_CAP_R=""
_PROMPT_ICON_JJ="󱗆"
_PROMPT_ICON_GIT=""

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

# Returns only the inner colored VCS text (empty if not in a JJ/Git repo).
_prompt_vcs_body() {
  local accent_alt="${THEME_COLOR_ACCENT_ALT:-#bb9af7}"
  local muted="${THEME_COLOR_MUTED:-#565f89}"
  local info="${THEME_COLOR_INFO:-#7dcfff}"
  local warn="${THEME_COLOR_WARN:-#e0af68}"
  local err="${THEME_COLOR_ERR:-#f7768e}"

  # 1. JJ-first (if inside a .jj repo and jj is available)
  # Uses change_id.shortest(8).prefix() / .rest() in a single call for jj-log-style highlighting.
  if (( $+commands[jj] )) && _prompt_find_up ".jj"; then
    local jj_info
    jj_info="$(jj --no-pager --ignore-working-copy log -r @ --no-graph \
      -T 'change_id.shortest(8).prefix() ++ "|" ++ change_id.shortest(8).rest() ++ "|" ++ bookmarks.join(",") ++ "|" ++ if(conflict, "!", "") ++ "|" ++ if(empty, "", "*")' \
      2>/dev/null)"
    if [[ -n "$jj_info" ]]; then
      local cid_prefix cid_rest bms conflict dirty
      IFS='|' read -r cid_prefix cid_rest bms conflict dirty <<< "$jj_info"
      local body="%F{${accent_alt}}${_PROMPT_ICON_JJ} %B${cid_prefix}%b%f%F{${muted}}${cid_rest}%f"
      [[ -n "$bms" ]] && body+=" %F{${info}}(${bms})%f"
      [[ -n "$dirty" ]] && body+="%F{${warn}}*%f"
      [[ -n "$conflict" ]] && body+="%F{${err}}!%f"
      printf '%s' "$body"
      return
    fi
  fi

  # 2. Git fallback (only when not in a JJ repo)
  if (( $+commands[git] )) && _prompt_find_up ".git"; then
    local branch
    branch="$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)"
    if [[ -n "$branch" ]]; then
      printf '%%F{%s}%s %s%%f' "$info" "$_PROMPT_ICON_GIT" "$branch"
    fi
  fi
}

_prompt_precmd() {
  local last_status=$?
  local c_dir_bg="${THEME_COLOR_BG_FLOAT:-#1f2335}"
  local c_dir_fg="${THEME_COLOR_ACCENT:-#7aa2f7}"
  local c_vcs_bg="${THEME_COLOR_SELECTION:-#283457}"
  local c_work_bg="${THEME_COLOR_BG_ALT:-#16161e}"
  local c_warn="${THEME_COLOR_WARN:-#e0af68}"
  local c_ok="${THEME_COLOR_OK:-#9ece6a}"
  local c_err="${THEME_COLOR_ERR:-#f7768e}"

  local line1=""

  # Optional leading [work] segment interlocking into the directory segment
  if [[ "${DOTFILES_PROFILE:-personal}" == "work" ]]; then
    line1+="%F{${c_work_bg}}${_PROMPT_CAP_L}%f%K{${c_work_bg}} %F{${c_warn}}work%f %F{${c_work_bg}}%K{${c_dir_bg}}${_PROMPT_CAP_R}%f"
  else
    line1+="%F{${c_dir_bg}}${_PROMPT_CAP_L}%f%K{${c_dir_bg}}"
  fi

  # Directory segment
  line1+=" %B%F{${c_dir_fg}}%~%f%b "

  # Interlocking VCS segment (concave left edge wraps around directory's convex right cap)
  local vcs_body="$(_prompt_vcs_body)"
  if [[ -n "$vcs_body" ]]; then
    line1+="%F{${c_dir_bg}}%K{${c_vcs_bg}}${_PROMPT_CAP_R}%f ${vcs_body} %k%F{${c_vcs_bg}}${_PROMPT_CAP_R}%f"
  else
    line1+="%k%F{${c_dir_bg}}${_PROMPT_CAP_R}%f"
  fi

  local glyph_color="$c_ok"
  (( last_status != 0 )) && glyph_color="$c_err"

  PROMPT="${line1}"$'\n'"%F{${glyph_color}}❯%f "
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd _prompt_precmd
