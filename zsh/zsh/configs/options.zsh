HISTFILE=$ZDOTDIR/zsh_history
HISTSIZE=50000
SAVEHIST=50000

setopt autocd correct interactivecomments magicequalsubst notify numericglobsort promptsubst
setopt hist_ignore_space hist_ignore_all_dups hist_save_no_dups
setopt hist_expire_dups_first hist_find_no_dups
# Write each command immediately (survives crashes) and record timestamps
setopt inc_append_history extended_history

