# Core aliases and lightweight tool hooks (guarded so missing tools never error).

# Dotfiles shortcuts
alias dots='dotfiles'
alias dots-st='dotfiles status'
alias dots-doc='dotfiles doctor'

# Modern CLI upgrades
if (( $+commands[eza] )); then
  alias ls='eza --group-directories-first'
  alias ll='eza -la --group-directories-first --git'
  alias lt='eza --tree --level=2'
fi

if (( $+commands[bat] )); then
  alias cat='bat --paging=never'
fi

# Navigation & environment hooks
if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh)"
fi

if (( $+commands[direnv] )); then
  eval "$(direnv hook zsh)"
fi

if (( $+commands[mise] )); then
  eval "$(mise activate zsh)"
fi
