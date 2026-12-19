vagrant-copy-id() {
    port=${1:-2222}
    ssh-keygen -f "/home/zf/.ssh/known_hosts" -R [127.0.0.1]:$port
    ssh-copy-id root@127.0.0.1 -p $port
}

vbox-start() {
    vboxmanage startvm "$1"
}

vbox-start-headless() {
    vboxheadless -s "$1"
}

vbox-list() {
    vboxmanage list vms | awk -vFPAT='([^ ]*)|("[^"]+")' '{print $1}'
}

_vbox_list() {
    _arguments ":::($(vbox-list))"
}
compdef _vbox_list vbox-start
compdef _vbox_list vbox-start-headless

virt-vnc(){
    virt_ip=$(grep -Eo '[0-9]+[.][0-9]+[.][0-9]+[.][0-9]+' <<< $VIRT_URI)
    port=$(virsh -c ${VIRT_URI:-qemu:///system} vncdisplay $1)
    echo $virt_ip:${port#*:}
    vncviewer -fullcolor -passwd ~/.vnc/passwd $virt_ip:${port#*:}
}

virt-hard-reset(){
    virsh -c ${VIRT_URI:-qemu:///system} destroy $1
    virsh -c ${VIRT_URI:-qemu:///system} start $1
}

virt-list(){
    virsh -c ${VIRT_URI:-qemu:///system} list | awk '/running/{print $2}'
}
_virt_list() {
    _arguments ":::($(virt-list))"
}
compdef _virt_list virt-vnc
compdef _virt_list virt-hard-reset

virt() {
    virsh -c ${VIRT_URI:-qemu:///system} $1 $2
}

_virt(){
    _arguments '1: :->action' '2: :->domain'
    case $state in
        action)
            _arguments "1: :(start suspend resume reset stop destory vncdisplay edit dumpxml domiflist)"
            ;;
        domain)
            _arguments "2: :($(virt-list))"
            ;;
    esac
}
compdef _virt virt
