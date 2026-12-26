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
    if [[ -n $INSIDE_EMACS && $INSIDE_EMACS != vterm ]]; then
        printf '\033AnSiTc %s\n' "$PWD"
    fi
    return 0
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _zf_python_chpwd
add-zsh-hook chpwd _zf_env_chpwd
add-zsh-hook chpwd _zf_emacs_chpwd
