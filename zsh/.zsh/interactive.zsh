autoload -Uz compinit add-zsh-hook edit-command-line
# compinit sources the dump as shell code. Keep it in a private directory.
() {
    local cache="${ZDOTDIR:-$HOME}/.zsh-cache" old_mask=$(umask)
    {
        umask 077
        [[ -d $cache ]] || command mkdir -m 700 -- "$cache"
        local -A info
        if [[ -d $cache && -O $cache && ! -L $cache ]] &&
           zmodload -F zsh/stat b:zstat && zstat -H info "$cache" && (( !(info[mode] & 8#77) )); then
            compinit -i -d "$cache/zcompdump-$ZSH_VERSION"
        else
            compinit -i -D
        fi
    } always {
        umask "$old_mask"
    }
}
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
setopt auto_cd auto_pushd pushd_ignore_dups pushd_silent extended_history hist_expire_dups_first
setopt interactive_comments no_beep no_flow_control pushd_minus long_list_jobs
setopt complete_in_word always_to_end combining_chars
alias l='ls -lah' la='ls -lAh' ll='ls -lh' lsa='ls -lah'
alias md='mkdir -p' rd=rmdir _='sudo '
alias egrep='grep -E' fgrep='grep -F'
() {
    local n
    for n in {1..9}; do alias "$n=cd -$n"; done
}

bindkey -v
zle -N edit-command-line
bindkey -M vicmd vv edit-command-line
bindkey '^P' up-history
bindkey '^N' down-history
bindkey '^?' backward-delete-char
bindkey '^H' backward-delete-char
bindkey '^W' backward-kill-word
bindkey '^R' history-incremental-search-backward
bindkey '^S' history-incremental-search-forward
bindkey '^A' beginning-of-line
bindkey '^E' end-of-line
bindkey '^[OH' beginning-of-line
bindkey '^[OF' end-of-line
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
source ~/.zsh/plugins/history-substring-search.zsh
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down
bindkey '^[OA' history-substring-search-up
bindkey '^[OB' history-substring-search-down

# Prefer GNU commands in interactive shells without changing PATH for scripts.
_zf_gnu_tools() {
    [[ $commands[whoami] == */gwhoami ]] && return 0
    local tool
    for tool in "$_zf_brew"/opt/{coreutils,findutils,gnu-sed,gnu-tar,grep,make}/libexec/gnubin/*(N-*); do
        hash "${tool:t}=${tool:A}"
    done
}
if [[ -x $_zf_brew/bin/gwhoami ]]; then
    add-zsh-hook preexec _zf_gnu_tools
fi

source ~/.zsh/hooks.zsh
source ~/.zsh/prompt.zsh
source ~/.zsh/svn-color.zsh
