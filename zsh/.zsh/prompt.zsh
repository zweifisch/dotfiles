# Keep Git output out of the prompt until the background check finishes.
setopt prompt_subst
PROMPT='%B%(?.%F{green}.%F{red})➜%b %F{cyan}%c%f ${_zf_git_prompt}'

_zf_git_status() {
    local line branch oid dirty
    while IFS= read -r line; do
        case $line in
            '# branch.oid '*) oid=${line##* } ;;
            '# branch.head '*) branch=${line##* } ;;
            '# '*) ;;
            *) dirty=' %F{yellow}✗'; break ;;
        esac
    done < <(command git --no-optional-locks status --porcelain=v2 --branch --ignore-submodules=dirty 2>/dev/null)
    [[ $branch == '(detached)' ]] && branch=${oid[1,7]}
    if [[ -n $branch ]]; then
        # Escape prompt sequences in branch names.
        print -r -- "%B%F{blue}git:(%b%F{red}${branch//\%/%%}%F{blue})$dirty%f "
    else
        print
    fi
}

_zf_git_ready() {
    local fd=$1 result
    zle -F "$fd"
    IFS= read -r -u "$fd" result
    exec {fd}<&-
    unset _zf_git_fd
    if [[ $result != "$_zf_git_prompt" ]]; then
        _zf_git_prompt=$result
        zle reset-prompt
    fi
}

_zf_prompt() {
    if [[ -n $_zf_git_fd ]]; then
        zle -F "$_zf_git_fd"
        exec {_zf_git_fd}<&-
        unset _zf_git_fd
    fi
    if [[ $PWD != "$_zf_git_dir" ]]; then
        _zf_git_prompt=''
        _zf_git_dir=$PWD
        printf '\033]7;file://%s%s\033\\' "$HOST" "${PWD//[^[:print:]]/}"
    fi
    exec {_zf_git_fd}< <(_zf_git_status)
    zle -F "$_zf_git_fd" _zf_git_ready
}
add-zsh-hook precmd _zf_prompt
