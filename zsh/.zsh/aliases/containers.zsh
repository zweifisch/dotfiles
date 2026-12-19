alias docker-rm-all='docker rm $(docker ps -a -q)'
alias docker-kill-all='docker kill $(docker ps -a -q)'
alias ds='docker service'

docker-bash(){
  docker exec -it $1 bash
}

docker-edit(){
  tempfile=$(mktemp)
  docker cp $1:$2 $tempfile
  vi $tempfile
  docker cp $tempfile $1:$2
}

_containers(){
    _arguments ":::($(docker ps --format '{{.Names}}'))"
}
compdef _containers docker-edit
compdef _containers docker-bash

alias dcp-upgrade='docker-compose up -d --build'
alias dcp-reload='docker-compose up -d'
alias dcp-restart='docker-compose restart'

docker-volume() {
    cd $(docker inspect $1 | jq -r '.[0].Mountpoint')
}

_volumes()
{
    _arguments ":::($(docker volume ls --format '{{.Name}}'))"
}
compdef _volumes docker-volume

with () {
    echo -n "$* "
    while read input; do
        eval "$* $input"
        echo -n "$* "
    done
    echo
}


docker-proxy () {
    sudo mkdir -p /etc/systemd/system/docker.service.d
    cat <<EOF | sudo tee /etc/systemd/system/docker.service.d/http-proxy.conf
[Service]
Environment="HTTP_PROXY=http://127.0.0.1:8118/"
Environment="HTTPS_PROXY=https://127.0.0.1:8118/"
Environment="NO_PROXY=127.0.0.1"
EOF
    sudo systemctl daemon-reload
    sudo systemctl restart docker
}

no-docker-proxy() {
    sudo rm /etc/systemd/system/docker.service.d/http-proxy.conf
    sudo systemctl daemon-reload
    sudo systemctl restart docker
}

pod-name() {
  kubectl -n $1 get pods -o name | grep $2 | awk -F / '{print $2}'
}

kube-cp (){
  kubectl -n $1 cp $3 $(pod-name $1 $2):$4
}

kube-log (){
  kubectl -n $1 logs -f $(pod-name $1 $2)
}

kube-exec () {
  kubectl -n $1 exec -it $(pod-name $1 $2) -- $@[3,-1]
}
