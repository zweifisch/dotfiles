alias curl-json="curl -H 'Content-Type: applicaiton/json' "
alias curl-ajax="curl -H 'X-Requested-With: XMLHttpRequest' "
alias curl-gzip="curl -H 'Accept-Encoding: gzip,deflate'"

alias privoxy-socks="privoxy $HOME/.privoxy.conf"

alias chrome='z chromium-browser --disk-cache-dir="/dev/shm/chrome/" &'
alias chrome-proxy='killall chromium-browser; z chromium-browser --disk-cache-dir="/dev/shm/chrome/" --proxy-server="socks5://localhost:7070" &'
alias chrome-dev='z chromium-browser --disk-cache-dir="/dev/shm/chrome/" --allow-file-access-from-files  --disable-web-security --remote-debugging-port=9222 &'

alias last-ips="last | awk '{print \$3}' | sort | uniq -c | sort -rnk1"


alias secure="chmod 600 $1"

start-wicd(){
    sudo wicd
    wicd-cli --wireless -c
}

wget-proxy(){
    url="$1"
    name="/tmp/wget-$2"
    host=${3:-proxy}
    ssh $host "wget -O $name '$url'"
    scp $host:$name $2
}

youtube-dl-proxy(){
    url="$1"
    name="/tmp/youtube-dl-$2"
    server=${3:-proxy}
    ssh $server "youtube-dl -o $name '$url'"
    scp $server:$name $2
}

wlan-ip() {
    ifconfig | grep -A 1 wlan0 | tail -1 | awk '{print $2}' | cut -c6-
}

proxied-git () {
    export GIT_PROXY_COMMAND=/tmp/git-proxy;

    if [ ! -f $GIT_PROXY_COMMAND ]; then
        cat > $GIT_PROXY_COMMAND <<EOF
#!/bin/bash
/bin/nc -x127.0.0.1:7070 -X5 \$*
EOF
        chmod +x $GIT_PROXY_COMMAND;
    fi

    git "$@"
}

alias tcpflow-on='sudo tcpflow -X /dev/null -i any -C -J port'

tcpdump-http() {
    port=${1:-80}
    sudo tcpdump -A -s 0 -i lo "tcp port $port and (((ip[2:2] - ((ip[0]&0xf)<<2)) - ((tcp[12]&0xf0)>>2)) != 0)"
}

ip-info() {
    curl ipinfo.io/$(host $1| head -1 | awk '{print $4}')
}

use-local-http-proxy() {
    export http_proxy=http://127.0.0.1:8123
    export https_proxy=http://127.0.0.1:8123
    export no_proxy=127.0.0.0/8,192.168.0.0/16
}

use-dev-http-proxy() {
    export http_proxy=http://127.0.0.1:8119
}

no-http-proxy() {
	unset http_proxy
	unset https_proxy
}

remove-all-tun() {
    ifconfig | grep 'tun[0-9]\+' | awk '{print $1}' | xargs -I % sudo ip link delete %
}

clear-iptables() {
    sudo iptables -F
    sudo iptables -X
    sudo iptables -t nat -F
    sudo iptables -t nat -X
    sudo iptables -t mangle -F
    sudo iptables -t mangle -X
    sudo iptables -P INPUT ACCEPT
    sudo iptables -P FORWARD ACCEPT
    sudo iptables -P OUTPUT ACCEPT
}

ssht() {
    ssh -t $@ "RCF=\$(mktemp); echo '$(xxd -p ~/.remote-bashrc)' | xxd -p -r > \$RCF; RCF=\$RCF bash --rcfile \$RCF"
}

sshtpass() {
    sshpass -p $1 ssh -t -p ${3:-22} $2 "bash --rcfile /dev/fd/3 3< <(echo \"$(cat ~/.remote-bashrc)\")"
}

sshs() {
    tmux new-session "ssht $1" \; split-window "ssht $2" \; split-window "ssht $3" \; select-layout even-vertical \; set synchronize-panes
}

invade() {
    ssh $1 mkdir -p /tmp/zf/bin
    scp $(which jq) $(which jo) $1:/tmp/zf/bin/
}

ip-geo(){
    curl "http://ip.cn/index.php?ip=$1"
}

ssh-copy-pub() {
    key=$1
    host=$2
    cat $key | ssh $host "mkdir -p ~/.ssh; cat >> ~/.ssh/authorized_keys"
}

alias wget-retry='wget -c --read-timeout 5 --tries 0'

get-href(){
    curl -sL $1 | sed 's/.*href="\([^"]*\)".*/\1/'
}

get-rpm(){
    get-href $1 | grep .rpm
}

wifi-password() {
	sudo sed -n "s/psk=//p" /etc/NetworkManager/system-connections/$1
}

wifi-connections() {
	ls /etc/NetworkManager/system-connections
}

_wifi-connections(){
    _arguments ":::($(wifi-connections))"
}
compdef _wifi-connections wifi-password

wifi-connect() {
	sudo nmcli c up id "$1"
}
compdef _wifi-connections wifi-connect

wifi-setup() {
    echo -n "name: "
    read name
    echo -n "password: "
    read password
    nmcli dev wifi con "$name" password "$password" name "$name"
}

vpn-start () {
    config_file_path=$(find ~/.vpns/$1 -name '*.ovpn')
    sudo openvpn --cd ~/.vpns/$1 --config $config_file_path
}

vpn-list() {
    find ~/.vpns -mindepth 1 -maxdepth 1 -type d -exec basename {} \;
}

_vpn_list() {
    _arguments ":::($(vpn-list))"
}
compdef _vpn_list vpn-start

ss-start () {
    sslocal -c ~/.ss/$1
}

ss-list() {
    ls ~/.ss
}

_ss_list() {
    _arguments ":::($(ss-list))"
}
compdef _ss_list ss-start

ss-share() {
    echo ss://$(echo $(jq -r .method ~/.ss/$1):$(jq -r .password ~/.ss/$1) | base64 -)@$(jq -r .server ~/.ss/$1):$(jq -r .server_port ~/.ss/$1) | qrencode -t png -o - -s 6 | display
}
compdef _ss_list ss-share

serve-on-port() {
    port=${1:-8888}
    access-port $port
    which http-server
    if [ $? = 0 ]; then
        http-server -p $port
    else
        python -m SimpleHTTPServer $port
    fi
}

access-port() {
    ip_address=$(ip address show dev wlan0 | grep inet | grep -v inet6 | sed 's/[^0-9]*\([0-9.]\+\).*/\1/')
    echo http://$ip_address:${1:-8888}
    qrencode -t UTF8 http://$ip_address:${1:-8888}
}

ssh-config-use() {
    ln -srf ~/.ssh/config.d/$1 ~/.ssh/config
}

ssh-config-list() {
    ls ~/.ssh/config.d
}

_ssh_config_list() {
    _arguments ":::($(ssh-config-list))"
}
compdef _ssh_config_list ssh-config-use

vlan_add() {
    ip link add link $1 name $1.$2 type vlan id $2
}

open-port() {
    iptables -A INPUT -p tcp --dport $1 -j ACCEPT
}

mitm-on () {
  iface=$(networksetup -listallnetworkservices | fzf)
  sudo networksetup -setwebproxy "$iface" 127.0.0.1 8080
  sudo networksetup -setsecurewebproxy "$iface" 127.0.0.1 8080
}
mitm-off () {
  iface=$(networksetup -listallnetworkservices | fzf)
  sudo networksetup -setwebproxystate "$iface" off
  sudo networksetup -setsecurewebproxystate "$iface" off
}
