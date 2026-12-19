alias pry='rlwrap -a pry'
alias erl='rlwrap -a erl'

alias droid='adb shell busybox'
alias dbox='dropbox'

alias start-adb='sudo `which adb` start-server'

alias dbox-crazy='echo 100000 | sudo tee /proc/sys/fs/inotify/max_user_watches'

alias datafart='curl --data-binary @- datafart.com'

alias notebook='ipython notebook --pylab=inline'
alias cling='cling  -Wc++11-extensions -std=c++11'

alias phplint='find . -name "*.php" -exec php -l {} \; | grep -v "No syntax errors detected in"'
alias composer='composer.phar'
alias get-composer='curl -s https://getcomposer.org/installer | php'

ghc-run(){
    ghc --make $1 && "./${1%.*}"
}

min-and-gzipped() {
    uglifyjs $1 | gzip -c | wc -c
}

runc(){
    cc -Wall -g $1.c -o $1.out && ./$1.out
    rm -f $1.out
}

list-clj-projects(){
    find ./ -maxdepth 2 -name project.clj
}

haxe-js(){
    class=${1%.*}
    haxe -js $class.js -main $class $1 && node $class.js
}

gg() {
    curl -Gs \
        -d v=1.0 \
        -d start=0 \
        -d rsz=6 \
        --data-urlencode q="$*" \
        http://ajax.googleapis.com/ajax/services/search/web | json responseData.results | json -a titleNoFormatting unescapedUrl content
}

cloc-all() {
    find -maxdepth 1 \! -iname ".*" \
        -printf "cloc %p | sed -n 9p | awk 'BEGIN{ORS=\" \"}{print \$5}';\necho %p | sed 's|^\\\\./||';\n" \
        | sh | sort -rnk1 | column -t | grep '^[0-9]\+'
}

ansible-role-init() {
    mkdir $1
    cd $1
    mkdir files handlers meta templates tasks vars
    cd ..
}

haxe-run() {
    haxe -js /tmp/haxe.js -main $1
    node /tmp/haxe.js
}

alias emacs-daemon="env LC_CTYPE=zh_CN.UTF-8 emacs --daemon"
alias e="emacsclient -nc"
alias em="env LC_CTYPE=zh_CN.UTF-8 emacs"

export LEIN_FAST_TRAMPOLINE=y

emacs-list () {
    emacsclient -e '(buffer-list)'
}

emacs-kill () {
    emacsclient -e '(kill-buffer "$1")'
}

alias android-platforms='ls $ANDROID_HOME/platforms'

android-update(){
    android update sdk -a -u -t $1 --proxy-port 8118 --proxy-host localhost --no-https
}

alias paket='mono ~/.setup/paket.exe'
alias nuget='mono ~/.setup/nuget.exe'

alias setup-nuget='wget http://nuget.org/nuget.exe -O ~/.setup/nuget.exe'

setup-paket() {
    tempdir="$(mktemp -d)"
    echo "$tempdir"
    nuget install paket -OutputDirectory "$tempdir"
    find "$tempdir" -name paket.exe -exec mv {} ~/.setup/paket.exe \;
}

alias rn=react-native

find-apk() {
    find -name "*.apk" | grep "release"
}

terse() {
  sed -e 's/^\s*#.*$//g;/^$/d' < $1 | vim -c 'set ft=dosini' -
}

alias npm-ls='npm ls --depth 0'
alias npm-deps="jq .dependencies < package.json"
alias npm-scripts="jq .scripts < package.json"

nx(){
    PATH=node_modules/.bin:$PATH $@
}
_nx()
{
    _arguments ":::($(ls node_modules/.bin))"
}
compdef _nx nx

co(){
    git checkout $1
}
_co(){
    _arguments "1: :($(git for-each-ref --sort=-committerdate --count=5 --format='%(refname:short)' refs/heads/))"
}
compdef _co co

ndeps() {
    cat package.json | jq -r .dependencies
}

crun() {
  [ "$#" -eq 0 ] && echo "Usage: crun <c_file> [compiler_options]" && return 1

  local src="$1"
  shift

  cc "$src" -o a.out "$@" && ./a.out
}

mix-test-changed () {
  mix test $(git status --short | grep test | awk '{print $2}')
}

mix-test-last-commit () {
  mix test $(git show --name-only --pretty="" HEAD | grep test)
}
