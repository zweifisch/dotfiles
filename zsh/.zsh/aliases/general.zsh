alias rm='rm -i'
alias mv='mv -i'
alias cp='cp -i'
alias mkdir='mkdir -p'
alias lt='tree -L 1'
alias ls='ls --color=auto'

alias ls-empty='find . -type f -empty -exec ls -l {} \;'
alias rm-empty='find . -type f -empty -delete'
alias rm-empty-dir='find . -type d -empty -delete'

alias rm-last='rm -i "$(ls -t | head -1)"'

(( $+commands[gdate] )) && alias date=gdate

alias timestamp='date +%s'

datetime(){
    date -d@$1 +%Y-%m-%d\ %H:%M:%S
}

alias vi="vim"
alias j="jobs -l"
alias grep='grep --colour'

grep-by-ext(){
    grep -rn --include="*.$1" ${@:2}
}

alias short-line='awk "length < 200"'

alias bc='bc -ql'

alias unrar-anyway='unrar x -kb -y'

quote(){
    curl --silent http://hackersays.com/quote | json c a
}

f(){
    find . -iname "*$1*"
}

hourglass(){ trap 'tput cnorm' EXIT INT;local s=$(($SECONDS +$1));(tput civis;while [[ $SECONDS -lt $s ]];do for f in '|' '\' '-' '/';do echo -n "$f" && sleep .2s && echo -n $'\b';done;done;);tput cnorm;}

rename-after-time(){
    target="$(dirname $1)/$(date -d now +%Y-%m-%d-%H-%M-%S).${1##*.}"
    mv "$1" "$target"
    echo "$target"
}

today(){
    date -d now +%Y-%m-%d
}

yesterday(){
    date -d "-1 day" +%Y-%m-%d
}

_mux(){
    _arguments ":::($(mux ls | tail -n +2))"
}
compdef _mux mux

_pman(){
    _arguments ":::($(php -r 'echo implode(PHP_EOL,get_defined_functions()["internal"]);'))"
}
compdef _pman pman

# On reload, keep the wrapper installed by mise.
if (( ! $+functions[command_not_found_handler] )); then
    command_not_found_handler() {
        case ${1: -1} in
            \?)
                man ${1:0: -1}
                ;;
            !)
                tsocks ${1:0: -1} ${@:2}
                ;;
            +)
                ;;
            *)
                case ${1:0:1} in
                    @)
                        ssh ${1:1} "${@:2}"
                        ;;
                    *)
                        exit 1
                esac
        esac
    }
fi

urls()
{
    results="$(tmux capture-pane \; show-buffer -b0 \; delete-buffer -b0 \
        | grep -P -o '(?:https?://|\bwww\.)[a-zA-Z0-9\-\@;\/?:&=%\$_.+!*\x27,~#]*(\([a-zA-Z0-9\-\@;\/?:&=%\$_.+!*\x27,~#]*\)|[a-zA-Z0-9\-\@;\/?:&=%\$_+*~])+' \
        | sort | uniq)"
    echo "$results" | nl -w 3 -s ': ' | sed -e "s/[0-9]\+:/\x1b[32m&\x1b[0m/"
    echo -n "===> "
    read num
    if [[ "$num" =~ ^[0-9]+$ ]]; then
        selected=$(sed -n "$num p" <<< "$results")
        xdg-open $selected
    fi
}

bd(){
    cd $(pwd | sed 's|\(.*/'$1'[^/]*/\).*|\1|')
}

nocolor(){
    sed -r "s/\x1B\[([0-9]{1,2}(;[0-9]{1,2})?)?[m|K]//g"
}

ranger-cd(){
    tempfile='/tmp/ranger-chosendir'
    ranger --choosedir="$tempfile" "${@:-$(pwd)}"
    test -f "$tempfile" && if [ "$(cat -- "$tempfile")" != "$(echo -n `pwd`)" ]; then
        cd -- "$(cat "$tempfile")"
    fi
    rm -f -- "$tempfile"
}

alias rcd=ranger-cd

alias tbl-header="sed -n '2 s/ *| */\n/pg' | sed -e '/^$/d'"

tbl-cell() {
    colnum=$(($1 + 1))
    rownum=${2:-1}
    rownum=$(($rownum + 3))
    sed -n "$rownum p" | cut -d'|' -f $colnum
}

tbl-row() {
    rownum=${1:-1}
    rownum=$(($rownum + 3))
    sed -n "$rownum p" | sed -n 's/ *| */\n/pg' | sed -e '/^$/d'
}

tbl-col() {
    colnum=${1:-1}
    colnum=$(($colnum + 1))
    head -n-1  | tail -n+4 | cut -d'|' -f $colnum
}

expand-tabs() {
    find . -name '*.'$1 ! -type d -exec bash -c 'expand -t 4 "$0" > /tmp/e && mv /tmp/e "$0"' {} \;
}

alias chinse-encoding="sed 'y/ＡＢＣＤＥＦＧＨＩＪＫＬＭＮＯＰＱＲＳＴＵＶＷＸＹＺａｂｃｄｅｆｇｈｉｊｋｌｍｎｏｐｑｒｓｔｕｖｗｘｙｚ０１２３４５６７８９/ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789/'"

binary-clock() {
    perl -e 'for(;;sleep 1){printf"\r"."%.4b "x6,split"",`date +%H%M%S`}'
}

dirdiff(){
	for file in $1/*; do
		cmp "$file" "$2/${file##*/}" || vimdiff "$file" "$2/${file##*/}"
	done
}

last-modified() {
    find . -type f -exec stat --format '%Y :%y %n' "{}" \; | sort -nr | cut -d: -f2- | head
}

trash () {
    mv "$1" ~/.trash/
}

alias smtp-date="date '+%a, %d %b %Y %H:%M:%S %z'"

whichweek(){
    expr 1 + $(date -d now +%U) $@
}

ws() {
    workspace="$HOME/.workspace/$(date +%Y)/week-$(whichweek $@)"
    if [ ! -d $workspace ]; then
        echo -n "workspace week-$(whichweek $@) not exist, create? [Ny] "
        read REPLY
        if [ $REPLY =~ ^[Yy]$ ]; then
            mkdir -p $workspace
        fi
    fi
    [ -d $workspace ] && cd $workspace
}

prev() {
    cd $(dirname $(pwd))/$(echo $(basename $(pwd))| sed -r 's/([^0-9]*)([0-9]+)([^0-9]*)/echo \1$(expr \2 - 1)\3/e')
}

next() {
    cd $(dirname $(pwd))/$(echo $(basename $(pwd))| sed -r 's/([^0-9]*)([0-9]+)([^0-9]*)/echo \1$(expr \2 + 1)\3/e')
}

calendar-year() {
    year=$(date +%Y)
    task calendar $year
}

alias empty='truncate -s 0'

alias pretty-path='echo $PATH | tr ":" "\n"'

yaml2json() {
    python -c 'import sys, yaml, json; json.dump(yaml.load(sys.stdin), sys.stdout, indent=4)'
}

later() {
    filename=$(echo "$1" | sed 's|\?.*||' | sed 's|/*$||' | sed 's|\.[^/]*$||' | awk -F '/' '{print $NF}')
    w3m -dump $1 > ${filename}.txt
}

alias rga='rg --no-ignore'

alias reload='fc -R'
