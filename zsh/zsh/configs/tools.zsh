# Cache a CLI tool's generated Zsh init script in ${XDG_CACHE_HOME:-$HOME/.cache}/zsh/<name>.zsh
# and compile it with zcompile for faster sourcing.
# Usage: _zsh_source_cached [-w <dep_path>]... <name> <command> [args...]
# Automatically tracks the resolved binary for <command> plus any extra -w paths
# (e.g. $STARSHIP_CONFIG). Regenerates when the cache is missing, empty, or older
# than any watched path; falls back to direct eval if the cache directory cannot
# be created or written (e.g. read-only filesystem).
_zsh_source_cached() {
    local -a _zsc_watch
    while [[ "$1" == "-w" && $# -ge 2 ]]; do
        _zsc_watch+=("$2")
        shift 2
    done

    local _zsc_name="$1"
    shift || return 1
    (( $# >= 1 )) || return 1

    local _zsc_cmd="$1"
    local _zsc_bin="${commands[$_zsc_cmd]}"
    if [[ -n "$_zsc_bin" ]]; then
        (( ${_zsc_watch[(Ie)$_zsc_bin]} )) || _zsc_watch+=("$_zsc_bin")
    elif [[ -e "$_zsc_cmd" ]]; then
        (( ${_zsc_watch[(Ie)$_zsc_cmd]} )) || _zsc_watch+=("$_zsc_cmd")
    fi

    local _zsc_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
    local _zsc_cache="${_zsc_dir}/${_zsc_name}.zsh"
    local _zsc_regen=0

    if [[ ! -s "$_zsc_cache" || ! -r "$_zsc_cache" ]]; then
        _zsc_regen=1
    else
        local _zsc_dep
        for _zsc_dep in "${_zsc_watch[@]}"; do
            if [[ -n "$_zsc_dep" && -e "$_zsc_dep" && "$_zsc_dep" -nt "$_zsc_cache" ]]; then
                _zsc_regen=1
                break
            fi
        done
    fi

    if (( _zsc_regen )); then
        local _zsc_out
        _zsc_out="$("$@")" || return $?
        [[ -n "$_zsc_out" ]] || return 0

        local _zsc_tmp="${_zsc_cache}.tmp.$$.$RANDOM"
        if command mkdir -p "$_zsc_dir" 2>/dev/null \
            && [[ -w "$_zsc_dir" ]] \
            && { print -r -- "$_zsc_out" >| "$_zsc_tmp"; } 2>/dev/null \
            && command mv -f "$_zsc_tmp" "$_zsc_cache" 2>/dev/null; then
            # Atomically compile bytecode to a temp .zwc file and rename into place so
            # concurrent shell startups never observe a missing or partially written .zwc.
            # -U prevents aliases from aliases.zsh (e.g. cat=bat) from being baked into .zwc.
            local _zsc_zwc_tmp="${_zsc_cache}.tmp.$$.$RANDOM.zwc"
            if zcompile -U "$_zsc_zwc_tmp" "$_zsc_cache" 2>/dev/null; then
                command mv -f "$_zsc_zwc_tmp" "${_zsc_cache}.zwc" 2>/dev/null || command rm -f "$_zsc_zwc_tmp" 2>/dev/null
            else
                command rm -f "$_zsc_zwc_tmp" 2>/dev/null
            fi
            source "$_zsc_cache"
        else
            command rm -f "$_zsc_tmp" 2>/dev/null
            eval "$_zsc_out"
        fi
    else
        source "$_zsc_cache"
    fi
}

# Initialize cached starship BEFORE `fnm env` mutates PATH so `$+commands[starship]`
# and `$+commands[fnm]` reuse the existing `$commands` hash table instead of
# triggering a 15-directory PATH rehash.
if (( $+commands[starship] )); then
    _zsh_source_cached \
        -w "${commands[starship]}" \
        -w "${STARSHIP_CONFIG:-$HOME/.config/starship.toml}" \
        starship starship init zsh
fi

# Keep fnm dynamic (do NOT cache): `fnm env` creates a unique per-shell temporary
# symlink under ~/.local/state/fnm_multishells/ on each startup, so caching its
# output would break multi-shell Node version switching.
if (( $+commands[fnm] )); then
    eval "$(fnm env --use-on-cd --shell zsh)"
fi

# Initialize deferred CLI tools in a single turbo hook instead of 4 separate
# zdharma-continuum/null clones.
_zsh_init_deferred_tools() {
    if (( $+commands[fzf] )); then
        # Ctrl+F also gets the cd-widget (fzf --zsh binds only ^T/^R/Alt+C and only
        # its own three keymaps) — bind it in insert and normal vi-mode maps.
        _zsh_source_cached fzf fzf --zsh
        bindkey -M viins "^F" fzf-cd-widget
        bindkey -M vicmd "^F" fzf-cd-widget
    fi

    if (( $+commands[zoxide] )); then
        _zsh_source_cached zoxide zoxide init --cmd cd zsh
    fi

    # Automatically load/unload .envrc files when entering/leaving directories.
    # Trigger _direnv_hook immediately so shells opened directly inside a
    # directory containing .envrc load it without waiting for the next prompt.
    if (( $+commands[direnv] )); then
        _zsh_source_cached direnv direnv hook zsh
        (( $+functions[_direnv_hook] )) && _direnv_hook
    fi

    # Corrects previous mistyped commands (e.g. type 'f' after an error)
    if (( $+commands[pay-respects] )); then
        _zsh_source_cached pay-respects pay-respects zsh
    fi
}

# `nocd` keeps $PWD at the user's directory during `atload` so `_direnv_hook` loads any .envrc there.
zinit wait"0a" lucid light-mode depth"1" nocd id-as"cli-tools-init" atload"_zsh_init_deferred_tools" for \
    zdharma-continuum/null

# Yazi file manager wrapper — cd to the last visited directory on exit
if command -v yazi > /dev/null; then
    y() {
        local tmp cwd
        tmp="$(mktemp -t "yazi-cwd.XXXXXX")" || return 1
        yazi --cwd-file="$tmp" "$@"
        cwd="$(command cat -- "$tmp" 2>/dev/null)"
        command rm -f -- "$tmp"
        if [[ -n "$cwd" && "$cwd" != "$PWD" && -d "$cwd" ]]; then
            builtin cd -- "$cwd" || return 1
        fi
    }
fi
