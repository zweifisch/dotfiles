wiki() {
    dig +short txt $1.wp.dg.cx
}

wiki-entry() {
    if [ -z "$WIKI_ROOT" ]; then
        echo "you have to set \$WIKI_ROOT"
        return 1
    fi
    if [ -z "$1" ]; then
        return 1
    fi
    entries="$(find $WIKI_ROOT -iname "*$1*" -type f)"
}

qq-dict() {
    curl -s "http://dict.qq.com/dict?q=$1"
}

bing-dict() {
    elinks -dump "http://www.bing.com/dict/search?q=$1" | less
}

alias define=bing-dict

givedef(){
    if [[ $# -ge 2 ]] then
        echo "givedef: too many arguments" >&2
        return 1
    else
        curl "dict://dict.org/d:$1"
    fi
}

alias get-bing-image='curl http://www.bing.com$(curl "http://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1" | jq -r .images[0].url) > $(date -d now +%Y-%m-%d).jpg'

zhihu-daily() {
    html="$(curl -sL daily.zhihu.com)"
    paste -d ' ' <(echo $html | pup -c ".box a attr{href}" | awk '{print "http://daily.zhihu.com"$1}') <(echo $html | pup -c ".box .title text{}")
}

oxford() {
    curl -s https://en.oxforddictionaries.com/definition/$1 | pup '.ind text{}'
}

rfc() {
    rfc_root=/usr/share/doc/RFC/links
    if [ -f $rfc_root/rfc$1.txt ]; then
        cat $rfc_root/rfc$1.txt | vi -
    fi
    if [ -f $rfc_root/rfc$1.txt.gz ]; then
        zcat $rfc_root/rfc$1.txt.gz | vi -
    fi
}
