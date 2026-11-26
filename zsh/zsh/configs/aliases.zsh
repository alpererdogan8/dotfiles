function pathprepend() { 
    for ARG in "$@"; do 
        if [ -d "$ARG" ] && [[ ":$PATH:" != *":$ARG:"* ]]; then 
            PATH="$ARG${PATH:+":$PATH"}"
        fi
    done
}

pathprepend "$HOME/bin" "$HOME/.cargo/bin"  # ~/.local/bin is already added in .zshenv

alias c='clear'
alias q='exit'
alias ..='cd ..'

alias ls='eza --icons --group-directories-first'
alias ll='eza --icons --all --long --group --no-quotes --time-style="+%a %b %e %H:%M:%S %Y" --group-directories-first'
alias lt='eza --icons --tree --level=2'

alias grep='rg'
alias lzd='lazydocker'
alias ta='tmux attach -t'
alias tl='tmux list-sessions'
alias tk='tmux kill-session -t'
alias tnew='tmux new-session -s'
alias tm='tmux attach -t main || tmux new-session -s main'
dt() {
    local repo
    repo=$(git -C "${ZDOTDIR:-$HOME/zsh/configs}" rev-parse --show-toplevel 2>/dev/null) || return 1
    cd -- "$repo"
}

# Safe deletion — moves to trash instead of permanently removing
[[ -x "$(command -v trash)" ]] && alias rm='trash'

# Copy the last executed command to the Wayland clipboard
alias cphist='fc -ln -1 | wl-copy'

# Jump to a fresh temporary directory
cdtmp() {
    cd "$(mktemp -d)" || return 1
}


if [[ -x "$(command -v nvim)" ]]; then
    alias n='nvim'
    alias vi='nvim'
    alias vim='nvim'
    alias lvim='NVIM_APPNAME=LazyVim nvim'
fi

[[ -x "$(command -v bat)" ]] && alias cat='bat'
