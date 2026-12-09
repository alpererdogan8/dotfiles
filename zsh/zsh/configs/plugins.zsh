# ZINIT_HOME is exported in env.zsh
if [[ ! -f "$ZINIT_HOME/zinit.zsh" ]]; then
  print -P "%F{yellow}Zinit not found, installing...%f"
  command mkdir -p "$(dirname "$ZINIT_HOME")"
  command git clone --depth 1 https://github.com/zdharma-continuum/zinit "$ZINIT_HOME"
fi

source "${ZINIT_HOME}/zinit.zsh"

function zvm_config() {
    ZVM_LINE_INIT_MODE=$ZVM_MODE_INSERT
    ZVM_CURSOR_STYLE_ENABLED=true
    ZVM_INSERT_MODE_CURSOR=$ZVM_CURSOR_BEAM
    ZVM_NORMAL_MODE_CURSOR=$ZVM_CURSOR_BLOCK
    ZVM_OPPEND_MODE_CURSOR=$ZVM_CURSOR_UNDERLINE
}

# Bind history-substring-search keys. Called from both zvm_after_init and the
# plugin's atload, because either can finish first; the widget guard avoids
# "no such widget" errors while the plugin is not loaded yet.
function _bind_history_search() {
    (( $+widgets[history-substring-search-up] )) || return 0
    bindkey '^[[A' history-substring-search-up    # Up arrow
    bindkey '^[[B' history-substring-search-down  # Down arrow
    bindkey '^[OA' history-substring-search-up    # Up arrow (application mode)
    bindkey '^[OB' history-substring-search-down  # Down arrow (application mode)
    bindkey -M vicmd 'k' history-substring-search-up
    bindkey -M vicmd 'j' history-substring-search-down
}

# Re-bind after vi-mode initializes to prevent key conflicts
function zvm_after_init() {
    _bind_history_search
}

# --- Synchronous (pre-prompt) ---
# ZVM invokes zvm_after_init automatically by name on init (no atload needed).
zinit light-mode depth"1" atinit"zvm_config" for \
    jeffreytse/zsh-vi-mode

zinit light-mode depth"1" blockf for \
    zsh-users/zsh-completions

autoload -Uz compinit
# Only regenerate .zcompdump once every 24 hours — skips the security/fpath scan on other startups.
# The (#q...) glob qualifier needs EXTENDED_GLOB, so enable it locally inside an anonymous function.
() {
    setopt local_options extended_glob
    local dump="${ZDOTDIR}/.zcompdump"
    # mh-24: dump exists and was modified less than 24 hours ago
    if [[ -n $dump(#qN.mh-24) ]]; then
        compinit -C -d "$dump"    # Fast load from cache (no disk scan)
    else
        compinit -d "$dump"       # Full check and regeneration (at most once a day)
        # compinit only rewrites the dump when fpath changed; touch it so the
        # 24h window restarts instead of doing a full check on every startup
        touch "$dump"
    fi
    # Atomically rebuild .zcompdump.zwc whenever it is missing or older than .zcompdump
    # (covers both the 24h regeneration branch and externally refreshed dumps).
    # -U prevents aliases from aliases.zsh from being baked into the bytecode.
    if [[ -f "$dump" && ( ! -f "${dump}.zwc" || "$dump" -nt "${dump}.zwc" ) ]]; then
        local zwc_tmp="${dump}.tmp.$$.$RANDOM.zwc"
        if zcompile -U "$zwc_tmp" "$dump" 2>/dev/null; then
            command mv -f "$zwc_tmp" "${dump}.zwc" 2>/dev/null || command rm -f "$zwc_tmp" 2>/dev/null
        else
            command rm -f "$zwc_tmp" 2>/dev/null
        fi
    fi
}

zinit light-mode depth"1" for \
    Aloxaf/fzf-tab

# --- Turbo wait"0a": widgets & utilities before autosuggestions/highlighting ---
# OMZP::git is intentionally not loaded: abbr.zsh covers the git shortcuts and
# its ~150 aliases clobbered the gb helper from git.zsh.
# OMZP::command-not-found is intentionally omitted: Fedora already provides a
# guarded command_not_found_handler via /etc/zshrc -> /etc/profile.d/PackageKit.sh.
# OMZP::sudo must load before zsh-syntax-highlighting so its widget is wrapped.
zinit wait"0a" lucid light-mode for \
    OMZP::sudo

# Fish-like abbreviation system: expansions are visible in history unlike aliases
# abbr.zsh is sourced via atload to ensure zsh-abbr is ready before definitions run
zinit wait"0a" lucid light-mode depth"1" atload'source "$ZDOTDIR/abbr.zsh"' for \
    olets/zsh-abbr

# Reminds you when a shorter alias exists for the command you just typed
zinit wait"0a" lucid light-mode depth"1" for \
    MichaelAquilina/zsh-you-should-use

# --- Turbo wait"0b": autosuggestions ---
zinit wait"0b" lucid light-mode depth"1" atload"_zsh_autosuggest_start" for \
    zsh-users/zsh-autosuggestions

# --- Turbo wait"0c": syntax highlighting, then history-substring-search & docker ---
zinit wait"0c" lucid light-mode depth"1" atload"ZSH_HIGHLIGHT_STYLES[comment]='fg=#ffffff,bold'" for \
    zsh-users/zsh-syntax-highlighting

# Prefix-based history search with up/down arrows (Fish-like behavior);
# must load immediately after zsh-syntax-highlighting.
zinit wait"0c" lucid light-mode depth"1" atload'HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_FOUND="bg=cyan,fg=black,bold"; HISTORY_SUBSTRING_SEARCH_HIGHLIGHT_NOT_FOUND="bg=red,fg=white,bold"; _bind_history_search' for \
    zsh-users/zsh-history-substring-search

zinit wait"0c" lucid light-mode for \
    OMZP::docker
