init-venv2(){
    virtualenv -p $(which python2) --no-site-packages ./.venv
    activate-venv
}

init-venv(){
    virtualenv -p $(which python3) --no-site-packages ./.venv
    activate-venv
}

activate-venv() {
    local env_dir=${1:-.venv} yn
    [[ -r $env_dir/bin/activate ]] || return 1
    if [[ -n $VIRTUAL_ENV ]]; then
        print -r -- "Already active: $VIRTUAL_ENV"
        return 0
    fi
    print -r -- "Activate $env_dir?"
    select yn in Yes No; do
        case $yn in
            Yes) source "$env_dir/bin/activate"; return $? ;;
            No) return 0 ;;
        esac
    done
}

venv-list() {
	find -maxdepth 1 -type d -iname ".*venv*" | sed "s/\.\/\.//"
}

venv-switch() {
	if [ -f .$1/bin/activate ]; then
		which deactivate &> /dev/null
		if [ $? = 0 ]; then
			deactivate
		fi
		source .$1/bin/activate
	fi
}

_venv_list() {
    _arguments ":::($(venv-list))"
}
compdef _venv_list venv-switch

load_env_sh() {
    local yn
    [[ -r ./env.sh ]] || return 1
    print -r -- "Source $PWD/env.sh?"
    select yn in Yes No; do
        case $yn in
            Yes) source ./env.sh; return $? ;;
            No) return 0 ;;
        esac
    done
}
