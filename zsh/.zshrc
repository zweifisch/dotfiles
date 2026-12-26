# Keep plugin paths local so nested shells reuse the same completion cache.
typeset +x FPATH
typeset -U fpath
fpath=("$HOME/.zsh/completions" $fpath)
typeset -U path

_zf_brew=${HOMEBREW_PREFIX:-/opt/homebrew}
[[ -d $_zf_brew/bin ]] && path=("$_zf_brew/bin" $path)
source ~/.zsh/interactive.zsh

unsetopt correct_all
unsetopt correct

setopt NOCLOBBER

export EDITOR="vim"

# Filter standalone commands only. Keep commands with arguments searchable.
_zf_history_filter() {
    case ${1%$'\n'} in
        ls|bg|fg|cd|..|mkdir) return 1 ;;
    esac
    return 0
}
add-zsh-hook zshaddhistory _zf_history_filter
export HISTSIZE=5000000
export HISTFILE=~/.zsh_history
export SAVEHIST=1000000
unsetopt INC_APPEND_HISTORY
setopt SHARE_HISTORY
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY

# Say how long a command took, if it took more than 30 seconds
export REPORTTIME=30

export VIDIR_EDITOR_ARGS='-c :set nolist | :set ft=vidir-ls'

export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=7'

() {
    local dir
    for dir in "$HOME"/{.bin,.local/bin,.cabal/bin,.kotlinc/bin,.gradle/bin,.cask/bin,.swift/usr/bin,.deno/bin} \
               ${ANDROID_HOME:+"$ANDROID_HOME/tools"} ${ANDROID_HOME:+"$ANDROID_HOME/platform-tools"}; do
        [[ -d $dir ]] && path=("$dir" $path)
    done
}

# OPAM configuration
if [ -f $HOME/.opam/opam-init/init.zsh ]; then
    source $HOME/.opam/opam-init/init.zsh
fi

source $HOME/.zsh-alias

if [[ -r ~/.dir_colors ]]; then
    if (( $+commands[gdircolors] )); then
        eval "$(gdircolors -b ~/.dir_colors)"
    elif (( $+commands[dircolors] )); then
        eval "$(dircolors -b ~/.dir_colors)"
    fi
fi

# local settings
if [ -f $HOME/.zshrc-local ]; then
	source $HOME/.zshrc-local
fi

typeset -aU go_paths
go_paths=(${(s/:/)GOPATH} "$HOME/.projects")
export GOPATH="${(j/:/)go_paths}"
unset go_paths

export PATH=$HOME/.projects/bin:$PATH

if [ -d "$HOME/.linuxbrew" ]; then
    export PATH="$HOME/.linuxbrew/bin:$PATH"
    export MANPATH="$HOME/.linuxbrew/share/man:$MANPATH"
    export INFOPATH="$HOME/.linuxbrew/share/info:$INFOPATH"
fi

if [[ $OSTYPE == darwin* ]]; then
    if [[ -z $JAVA_HOME || ! -x $JAVA_HOME/bin/java ]]; then
        if [[ -x $_zf_brew/opt/openjdk/libexec/openjdk.jdk/Contents/Home/bin/java ]]; then
            export JAVA_HOME="$_zf_brew/opt/openjdk/libexec/openjdk.jdk/Contents/Home"
        elif [[ -x /usr/libexec/java_home ]]; then
            export JAVA_HOME=$(/usr/libexec/java_home)
        fi
    fi
elif [ -d /usr/lib/jvm/java-1.8.0-openjdk-amd64 ]; then
    export JAVA_HOME=/usr/lib/jvm/java-1.8.0-openjdk-amd64
fi

# Prefer the completion registered by compinit.
if (( ! $+_comps[kubectl] && $+commands[kubectl] )); then
    _load_kubectl_completion() {
        local script
        script=$(kubectl completion zsh) || return
        eval "$script" || return
        _kubectl "$@"
    }
    compdef _load_kubectl_completion kubectl
fi

() {
    local dir
    for dir in "$HOME"/{.luarocks/bin,.config/yarn/global/node_modules/.bin,.yarn/bin}; do
        [[ -d $dir ]] && path=("$dir" $path)
    done
}

[[ -r ~/.nix-profile/etc/profile.d/nix.sh ]] && source ~/.nix-profile/etc/profile.d/nix.sh

if [[ -d $HOME/.local/share/pnpm ]]; then
    export PNPM_HOME="$HOME/.local/share/pnpm"
    path=("$PNPM_HOME" $path)
fi

[ -f "${GHCUP_INSTALL_BASE_PREFIX:=$HOME}/.ghcup/env" ] && source "${GHCUP_INSTALL_BASE_PREFIX:=$HOME}/.ghcup/env"

export LANG="en_US.UTF-8"

# Run direnv directly without regenerating its shell integration on startup.
if (( $+commands[direnv] )); then
    _direnv_hook() {
        setopt localtraps
        trap '' INT
        eval "$("$_zf_direnv_bin" export zsh)"
    }
    _zf_direnv_bin=$commands[direnv]
    # Refresh the environment before project-specific hooks run.
    precmd_functions=(_direnv_hook ${precmd_functions:#_direnv_hook})
    chpwd_functions=(_direnv_hook ${chpwd_functions:#_direnv_hook})
fi

if [[ -d $HOME/.bun/bin ]]; then
    export BUN_INSTALL="$HOME/.bun"
    path=("$BUN_INSTALL/bin" $path)
    [[ -s $BUN_INSTALL/_bun ]] && source "$BUN_INSTALL/_bun"
fi

[[ -d $_zf_brew/opt/gnu-getopt/bin ]] && path=("$_zf_brew/opt/gnu-getopt/bin" $path)
[[ -n $JAVA_HOME && -x $JAVA_HOME/bin/java ]] && path=("$JAVA_HOME/bin" $path)

if [[ -o zle && -t 0 ]]; then
    if [[ -r $_zf_brew/opt/fzf/shell/completion.zsh && -r $_zf_brew/opt/fzf/shell/key-bindings.zsh ]]; then
        source "$_zf_brew/opt/fzf/shell/completion.zsh"
        source "$_zf_brew/opt/fzf/shell/key-bindings.zsh"
    elif [[ -r ~/.fzf.zsh ]]; then
        source ~/.fzf.zsh
    fi
fi

(( $+commands[mise] )) && eval "$(mise activate zsh)"

# Vterm appends its directory marker to the fully configured Zsh prompt.
if [[ $INSIDE_EMACS == vterm && -n $EMACS_VTERM_PATH &&
      -r "$EMACS_VTERM_PATH/etc/emacs-vterm-zsh.sh" ]]; then
    source "$EMACS_VTERM_PATH/etc/emacs-vterm-zsh.sh"
fi

source ~/.zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
