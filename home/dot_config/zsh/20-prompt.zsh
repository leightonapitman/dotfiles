# Hand-crafted native Zsh prompt: JJ-first, Git fallback, interlocking rounded pills from shared/theme.lua.
# Uses Nerd Font Powerline rounded caps (U+E0B6 / U+E0B4) + VCS glyphs (nf-md-bird for JJ,  for Git).

setopt PROMPT_SUBST

# Nerd Font Powerline rounded pill caps & VCS symbols (literal UTF-8 so locale never breaks parsing)
# JJ icon: nf-md-bird (U+F15C6). Alternative: nf-fa-dove (U+ED99: ).
_PROMPT_CAP_L=""
_PROMPT_CAP_R=""
_PROMPT_ICON_JJ="󱗆"
_PROMPT_ICON_GIT=""
_PROMPT_ICON_WORK=""     # nf-fa-briefcase (U+F0B1)
_PROMPT_ICON_PERSONAL="" # nf-fa-home (U+F015)
_PROMPT_ICON_BOOKMARK="󰃀"          # nf-md-bookmark (U+F00C0): @ is the tip of a local bookmark
_PROMPT_ICON_BOOKMARK_ANCESTOR="󰃃" # nf-md-bookmark_outline (U+F00C3): @ is a mutable ancestor of a local bookmark

# Fast ancestor check in pure Zsh so we never spawn jj/git outside a repo.
# On success, sets REPLY to the directory that contains the target.
_prompt_find_up() {
  local target="$1"
  local dir="$PWD"
  while [[ -n "$dir" ]]; do
    if [[ -d "$dir/$target" ]]; then
      REPLY="$dir"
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
  local err="${THEME_COLOR_ERR:-#f7768e}"

  # 1. JJ-first (if inside a .jj repo and jj is available)
  # Uses change_id.shortest(8).prefix() / .rest() in a single call for jj-log-style highlighting.
  # Bookmark marker: "@" when @ has a local bookmark, "-" when @ is a mutable ancestor of one.
  if (( $+commands[jj] )) && _prompt_find_up ".jj"; then
    local jj_info
    jj_info="$(jj --no-pager --ignore-working-copy log -r @ --no-graph \
      -T 'change_id.shortest(8).prefix() ++ "|" ++ change_id.shortest(8).rest() ++ "|" ++ if(local_bookmarks.len() > 0, "@", if(self.contained_in("::bookmarks() & mutable()"), "-", "")) ++ "|" ++ if(conflict, "!", "") ++ "|" ++ if(empty, "", "*")' \
      2>/dev/null)"
    if [[ -n "$jj_info" ]]; then
      local cid_prefix cid_rest bookmark conflict dirty
      IFS='|' read -r cid_prefix cid_rest bookmark conflict dirty <<< "$jj_info"
      local body="%F{${accent_alt}}${_PROMPT_ICON_JJ} %B${cid_prefix}%b%f%F{${muted}}${cid_rest}%f"
      [[ -n "$dirty" ]] && body+="%F{${muted}}*%f"
      [[ -n "$conflict" ]] && body+="%F{${err}}!%f"
      [[ "$bookmark" == "@" ]] && body+=" %F{${accent_alt}}${_PROMPT_ICON_BOOKMARK}%f"
      [[ "$bookmark" == "-" ]] && body+=" %F{${accent_alt}}${_PROMPT_ICON_BOOKMARK_ANCESTOR}%f"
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
  local c_muted="${THEME_COLOR_MUTED:-#565f89}"
  local c_warn="${THEME_COLOR_WARN:-#e0af68}"
  local c_ok="${THEME_COLOR_OK:-#9ece6a}"
  local c_err="${THEME_COLOR_ERR:-#f7768e}"

  local line1=""

  # Optional leading profile pill (work / personal icon) interlocking into the directory segment
  if [[ "${DOTFILES_PROMPT_SHOW_PROFILE_ICON:-1}" == 1 ]]; then
    local icon="$_PROMPT_ICON_PERSONAL" icon_color="$c_ok"
    if [[ "${DOTFILES_PROMPT_PROFILE:-personal}" == "work" ]]; then
      icon="$_PROMPT_ICON_WORK" icon_color="$c_warn"
    fi
    line1+="%F{${c_vcs_bg}}${_PROMPT_CAP_L}%f%K{${c_vcs_bg}} %F{${icon_color}}${icon}%f %F{${c_vcs_bg}}%K{${c_dir_bg}}${_PROMPT_CAP_R}%f"
  else
    line1+="%F{${c_dir_bg}}${_PROMPT_CAP_L}%f%K{${c_dir_bg}}"
  fi

  # user@host, only over SSH
  if [[ "${DOTFILES_PROMPT_SHOW_HOST_ON_SSH:-1}" == 1 && -n "${SSH_CONNECTION}${SSH_TTY}" ]]; then
    line1+=" %F{${c_muted}}%n@%m%f"
  fi

  # Directory segment: inside a JJ/Git repo, show the path from the repo root (e.g. dotfiles/home/zsh).
  # Keeps at most max_directories trailing folders (plus the repo name), e.g. dotfiles/…/c/d/e/f/g.
  local max_dirs="${DOTFILES_PROMPT_MAX_DIRECTORIES:-5}"
  local repo_root=""
  _prompt_find_up ".jj" && repo_root="$REPLY"
  _prompt_find_up ".git" && (( ${#REPLY} > ${#repo_root} )) && repo_root="$REPLY"
  if [[ -n "$repo_root" && "$repo_root" != "$HOME" && "$repo_root" != "/" ]]; then
    local rel="${repo_root:t}${PWD#$repo_root}"
    local -a parts=( ${(s:/:)${PWD#$repo_root}} )
    if (( max_dirs > 0 && ${#parts} > max_dirs )); then
      rel="${repo_root:t}/…/${(j:/:)parts[-max_dirs,-1]}"
    fi
    _PROMPT_DIR="${rel//\%/%%}"
    # Referenced as ${_PROMPT_DIR} (not inlined) so PROMPT_SUBST never evaluates $(...) in directory names.
    line1+=' %B%F{'"${c_dir_fg}"'}${_PROMPT_DIR}%f%b '
  elif (( max_dirs > 0 )); then
    line1+=" %B%F{${c_dir_fg}}%($(( max_dirs + 1 ))~|…/%${max_dirs}~|%~)%f%b "
  else
    line1+=" %B%F{${c_dir_fg}}%~%f%b "
  fi

  # Interlocking VCS segment (concave left edge wraps around directory's convex right cap)
  local vcs_body="$(_prompt_vcs_body)"
  if [[ -n "$vcs_body" ]]; then
    line1+="%F{${c_dir_bg}}%K{${c_vcs_bg}}${_PROMPT_CAP_R}%f ${vcs_body} %k%F{${c_vcs_bg}}${_PROMPT_CAP_R}%f"
  else
    line1+="%k%F{${c_dir_bg}}${_PROMPT_CAP_R}%f"
  fi

  # Duration of the last command, when it ran at least command_duration_threshold seconds
  local threshold="${DOTFILES_PROMPT_COMMAND_DURATION_THRESHOLD:-3}"
  if [[ -n "$_PROMPT_CMD_START" ]]; then
    local -i elapsed=$(( EPOCHREALTIME - _PROMPT_CMD_START ))
    unset _PROMPT_CMD_START
    if (( threshold > 0 && elapsed >= threshold )); then
      local took=""
      (( elapsed >= 3600 )) && took+="$(( elapsed / 3600 ))h"
      (( elapsed >= 60 )) && took+="$(( elapsed % 3600 / 60 ))m"
      took+="$(( elapsed % 60 ))s"
      line1+=" %F{${c_warn}}took ${took}%f"
    fi
  fi

  local glyph_color="$c_ok"
  (( last_status != 0 )) && glyph_color="$c_err"

  PROMPT="${line1}"$'\n'"%F{${glyph_color}}❯%f "
}

_prompt_preexec() {
  _PROMPT_CMD_START="$EPOCHREALTIME"
}

zmodload zsh/datetime
autoload -Uz add-zsh-hook
add-zsh-hook precmd _prompt_precmd
add-zsh-hook preexec _prompt_preexec
