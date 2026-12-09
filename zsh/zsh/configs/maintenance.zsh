# Shell and plugin maintenance helpers (sourced from .zshrc after plugins.zsh)

# Run routine zinit updates, plugin compilation, cache cleanup, and completion dump rebuild.
zmaint() {
    (( $+functions[zinit] )) || { print "zinit not loaded"; return 1 }

    print -P "%F{cyan}==> Updating zinit...%f"
    zinit self-update || print -P "%F{red}zinit self-update failed%f"

    print -P "%F{cyan}==> Updating plugins...%f"
    zinit update --all --parallel || print -P "%F{red}zinit update failed%f"

    print -P "%F{cyan}==> Cleaning stale completions...%f"
    zinit cclear || print -P "%F{red}zinit cclear failed%f"

    print -P "%F{cyan}==> Compiling plugins...%f"
    zinit compile --all || print -P "%F{red}zinit compile failed%f"

    print -P "%F{cyan}==> Rebuilding completion dump...%f"
    local dump="${ZDOTDIR:-$HOME/zsh/configs}/.zcompdump"
    local zwc_tmp="${dump}.tmp.$$.$RANDOM.zwc"
    {
        command rm -f "$dump" "${dump}.zwc" &&
        autoload -Uz compinit &&
        compinit -d "$dump" &&
        zcompile -U "$zwc_tmp" "$dump" &&
        command mv -f "$zwc_tmp" "${dump}.zwc"
    } || {
        command rm -f "$zwc_tmp" 2>/dev/null
        print -P "%F{red}completion dump rebuild failed%f"
    }

    local starship_cache="${STARSHIP_CACHE:-$HOME/.starship/cache}"
    if [[ -d "$starship_cache" ]]; then
        print -P "%F{cyan}==> Clearing starship cache...%f"
        command rm -rf "$starship_cache" && command mkdir -p "$starship_cache" ||
            print -P "%F{red}starship cache cleanup failed%f"
    fi

    local zsh_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
    if [[ -d "$zsh_cache" ]]; then
        print -P "%F{cyan}==> Clearing cached tool init scripts...%f"
        command rm -rf -- "$zsh_cache" ||
            print -P "%F{red}zsh tool cache cleanup failed%f"
    fi

    print -P "%F{green}==> Maintenance complete. Run 'exec zsh' to reload the shell.%f"
}

alias zup=zmaint
