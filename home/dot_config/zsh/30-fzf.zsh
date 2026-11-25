# fzf integration: Ctrl-R fuzzy search over native Zsh history, themed from shared/theme.lua.

if (( $+commands[theme-export] )); then
  eval "$(theme-export fzf "${DOTFILES_THEME:-tokyonight}" 2>/dev/null)"
fi

if (( $+commands[fd] )); then
  export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git --exclude .jj'
  export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
fi

export FZF_CTRL_R_OPTS="--sort --exact --preview 'echo {}' --preview-window down:3:hidden:wrap --bind '?:toggle-preview'"

if (( $+commands[fzf] )); then
  # Modern fzf (>= 0.48) ships native shell integration via `fzf --zsh`.
  if fzf --zsh >/dev/null 2>&1; then
    source <(fzf --zsh)
  elif [[ -f /opt/homebrew/opt/fzf/shell/key-bindings.zsh ]]; then
    source /opt/homebrew/opt/fzf/shell/key-bindings.zsh
    [[ -f /opt/homebrew/opt/fzf/shell/completion.zsh ]] && source /opt/homebrew/opt/fzf/shell/completion.zsh
  fi
fi
