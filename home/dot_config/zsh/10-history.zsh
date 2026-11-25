# Explicit Zsh history configuration (SHARE_HISTORY + hygiene).

mkdir -p "$XDG_STATE_HOME/zsh"
export HISTFILE="$XDG_STATE_HOME/zsh/history"
export HISTSIZE=100000
export SAVEHIST=100000

setopt EXTENDED_HISTORY       # Record timestamp and duration for each command
setopt SHARE_HISTORY          # Share history immediately across all open Rex panes/tabs
setopt HIST_EXPIRE_DUPS_FIRST # Expire duplicate entries first when trimming history
setopt HIST_IGNORE_DUPS       # Ignore consecutive duplicate commands
setopt HIST_IGNORE_ALL_DUPS   # Remove older duplicate entries from history
setopt HIST_FIND_NO_DUPS      # Do not display duplicates when searching history
setopt HIST_SAVE_NO_DUPS      # Do not write duplicate entries to HISTFILE
setopt HIST_REDUCE_BLANKS     # Strip superfluous whitespace
setopt HIST_IGNORE_SPACE      # Prefix any command with a space to keep it out of history
setopt HIST_VERIFY            # Show expanded history command before executing
