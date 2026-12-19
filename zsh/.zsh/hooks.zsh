# Only deactivate environments that this hook activated.
_zf_python_chpwd() {
    if [[ -n $_zf_venv_root && $PWD != "$_zf_venv_root" && $PWD != "$_zf_venv_root"/* ]]; then
        if [[ $VIRTUAL_ENV == "$_zf_venv" ]] && (( $+functions[deactivate] )); then
            deactivate
        fi
        unset _zf_venv_root _zf_venv
    fi
    [[ -z $VIRTUAL_ENV && -t 0 ]] || return 0
    local candidate
    for candidate in .venv .virtualenv; do
        [[ -r $candidate/bin/activate ]] || continue
        if activate-venv "$candidate" && [[ -n $VIRTUAL_ENV ]]; then
            _zf_venv_root=$PWD
            _zf_venv=$VIRTUAL_ENV
        fi
        break
    done
    return 0
}

# Prefer direnv for reversible changes. Never source env.sh without confirmation.
_zf_env_chpwd() {
    if [[ -n $_zf_env_root ]]; then
        [[ $PWD == "$_zf_env_root" || $PWD == "$_zf_env_root"/* ]] && return 0
        unset _zf_env_root
    fi
    if [[ -t 0 && -r ./env.sh && ! -f .envrc ]]; then
        load_env_sh && _zf_env_root=$PWD
    fi
    return 0
}

_zf_emacs_chpwd() {
    if [[ -n $INSIDE_EMACS ]]; then
        printf '\033AnSiTc %s\n' "$PWD"
    fi
    return 0
}

# Track nested projects so leaving a child restores its parent's version.
typeset -ga _zf_node_roots _zf_node_versions
_zf_node_chpwd() {
    (( $+functions[nvm] )) || return 0
    local previous root
    while (( $#_zf_node_roots )); do
        root=${_zf_node_roots[-1]}
        [[ $PWD == "$root" || $PWD == "$root"/* ]] && break
        previous=${_zf_node_versions[-1]}
        if [[ $previous == none ]]; then
            nvm deactivate --silent || return 0
        else
            nvm use --silent "$previous" || return 0
        fi
        _zf_node_roots[-1]=()
        _zf_node_versions[-1]=()
    done
    if [[ -f .nvmrc && -r .nvmrc && $PWD != "${_zf_node_roots[-1]}" ]]; then
        previous=$(nvm current) || return 0
        if nvm use; then
            _zf_node_versions+=("$previous")
            _zf_node_roots+=("$PWD")
        fi
    fi
    return 0
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _zf_python_chpwd
add-zsh-hook chpwd _zf_env_chpwd
add-zsh-hook chpwd _zf_emacs_chpwd
add-zsh-hook chpwd _zf_node_chpwd
