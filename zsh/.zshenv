export ZDOTDIR=$HOME/zsh/configs

# Keep PATH deduplicated in every shell (including nested non-interactive zsh -c)
typeset -U path PATH
export PNPM_HOME="$HOME/.local/share/pnpm"
path=("$PNPM_HOME" "$HOME/.local/bin" $path)
export PATH

# Avoid /etc/profile.d/wezterm.sh forking cat/bat for hostname inside WezTerm,
# and skip WezTerm shell integration entirely in other terminals (Ghostty, Kitty, etc.).
export WEZTERM_HOSTNAME="$HOST"
if [[ "${TERM_PROGRAM:-}" != "WezTerm" && -z "${WEZTERM_EXECUTABLE:-}" ]]; then
    export WEZTERM_SHELL_SKIP_ALL=1
fi

