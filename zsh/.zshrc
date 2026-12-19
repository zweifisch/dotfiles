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

# export ANDROID_HOME=$HOME/.android-sdk-linux


pathes=(
$HOME/.bin
$HOME/.local/bin
$HOME/.cabal/bin
${ANDROID_HOME:+$ANDROID_HOME/tools}
${ANDROID_HOME:+$ANDROID_HOME/platform-tools}
$HOME/.kotlinc/bin
$HOME/.gradle/bin
$HOME/.cask/bin
$HOME/.swift/usr/bin
$HOME/Library/Python/3.7/bin
$HOME/.deno/bin
)

for p in $pathes; do
	if [ -d $p ]; then
		export PATH=$p:$PATH
	fi
done

if [ -d $HOME/.rbenv/bin ]; then
	export PATH=$HOME/.rbenv/bin:$PATH
	if [[ -x $(which rbenv) ]]; then
		eval "$(rbenv init -)"
	fi
fi

if [ -d $HOME/.pyenv ]; then
	export PYENV_ROOT="$HOME/.pyenv"
	export PATH="$PYENV_ROOT/bin:$PATH"
	eval "$(pyenv init -)"
fi

export NVM_DIR="$HOME/.nvm"
if [ -f "$NVM_DIR/nvm.sh" ]; then
    # Keep Node and npm-installed executables available to scripts before nvm loads.
    () {
        local version
        local -a matches
        if [[ $NVM_BIN != "$NVM_DIR"/versions/node/*/bin || ${commands[node]} != "$NVM_BIN/node" ]]; then
            [[ -r $NVM_DIR/alias/default ]] && version=$(<"$NVM_DIR/alias/default")
            # Let NVM resolve symbolic aliases and ambiguous versions itself.
            if [[ $version == v<-> ]]; then
                matches=("$NVM_DIR"/versions/node/"$version".*/bin/node(N*))
            fi
            if (( $#matches != 1 )); then
                source "$NVM_DIR/nvm.sh"
                return
            fi
            export NVM_BIN=${matches[1]:h}
            export NVM_INC=${NVM_BIN:h}/include/node
            path=("$NVM_BIN" $path)
        fi
        nvm() {
            unfunction nvm
            source "$NVM_DIR/nvm.sh" --no-use || return
            nvm "$@"
        }
    }
fi

if [ -f $HOME/.gvm/scripts/gvm ]; then
    source $HOME/.gvm/scripts/gvm
fi

if [ -f $HOME/.ppa ]; then
    uname -a | grep -i ubuntu > /dev/null && source $HOME/.ppa
fi

# OPAM configuration
if [ -f $HOME/.opam/opam-init/init.zsh ]; then
    source $HOME/.opam/opam-init/init.zsh
fi

export ELM_HOME=${NODE_PATH//:/}/elm/share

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

export PATH="$HOME/.yarn/bin:$HOME/.config/yarn/global/node_modules/.bin:$HOME/.luarocks/bin:$PATH"

# export ZPLUG_HOME=/usr/local/opt/zplug
# source $ZPLUG_HOME/init.zsh


[[ -r ~/.nix-profile/etc/profile.d/nix.sh ]] && source ~/.nix-profile/etc/profile.d/nix.sh

if [[ -d $HOME/.local/share/pnpm ]]; then
    export PNPM_HOME="$HOME/.local/share/pnpm"
    path=("$PNPM_HOME" $path)
fi

[ -f "${GHCUP_INSTALL_BASE_PREFIX:=$HOME}/.ghcup/env" ] && source "${GHCUP_INSTALL_BASE_PREFIX:=$HOME}/.ghcup/env"

# Wasmer
# export WASMER_DIR="$HOME/.wasmer"
# [ -s "$WASMER_DIR/wasmer.sh" ] && source "$WASMER_DIR/wasmer.sh"
# . "$HOME/.wasmedge/env"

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

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# Bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

export PATH="$HOME/.poetry/bin:$PATH"
export PATH="/usr/local/opt/gnu-getopt/bin:$PATH"
[[ -n $JAVA_HOME && -x $JAVA_HOME/bin/java ]] && path=("$JAVA_HOME/bin" $path)

if [[ -r $_zf_brew/opt/fzf/shell/completion.zsh && -r $_zf_brew/opt/fzf/shell/key-bindings.zsh ]]; then
    source "$_zf_brew/opt/fzf/shell/completion.zsh"
    source "$_zf_brew/opt/fzf/shell/key-bindings.zsh"
elif [[ -r ~/.fzf.zsh ]]; then
    source ~/.fzf.zsh
fi

(( $+commands[mise] )) && eval "$(mise activate zsh)"
source ~/.zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
