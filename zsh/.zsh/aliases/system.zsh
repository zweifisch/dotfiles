alias psc='ps xawf -eo pid,user,cgroup,args'

alias mem-usage='free -m | sed -n 3p | sed "s/[^0-9]\+\([0-9]\+\) \+\([0-9]\+\)/scale=2;\1*100\/(\1+\2)/" | bc'

if [ -e /usr/bin/service ]; then
    start(){ sudo service $1 start }
    status(){ sudo service $1 status }
    stop(){ sudo service $1 stop }
    restart(){ sudo service $1 restart }
    # reload(){ sudo service $1 reload }
fi

if [ -e /bin/systemctl ]; then
    alias start='sudo systemctl start'
    alias stop='sudo systemctl stop'
    alias status='sudo systemctl status'
    alias restart='sudo systemctl restart'
fi

if (( $+commands[grc] )); then
    alias colourify="$commands[grc] -es --colour=auto"
    alias diff='colourify diff'
    alias make='colourify make'
    # alias gcc='colourify gcc'
    alias g++='colourify g++'
    alias as='colourify as'
    alias ld='colourify ld'
    alias netstat='colourify netstat'
    alias ping='colourify ping'
    alias traceroute='colourify /usr/sbin/traceroute'
fi


if (( $+commands[apt-get] )); then
    yaourt-install(){
        results="$(apt-cache search $1)"
        echo "$results" | nl -w 3 -s ': ' | sed -e "s/[0-9]\+:/\x1b[32m&\x1b[0m/"
        echo -n "===> "
        read num
        if [[ "$num" =~ ^[0-9]+$ ]]; then
            selected=$(sed -n "$num s/\([^ ]\) .*/\1/p" <<< "$results")
            echo "selected package: $selected"
            sudo apt-get install $selected
        fi
    }
    yaourt-remove(){
        results="$(dpkg --get-selections | grep -i $1 | grep -v deinstall | cut -f 1)"
        echo "$results" | nl -w 3 -s ': ' | sed -e "s/[0-9]\+:/\x1b[32m&\x1b[0m/"
        echo -n "===> "
        read num
        if [[ "$num" =~ ^[0-9]+$ ]]; then
            selected=$(sed -n "$num s/\([^ ]\) .*/\1/p" <<< "$results")
            selected=$(sed -n "$num p" <<< "$results")
            echo "selected package: $selected"
            sudo apt-get remove $selected
        fi
    }
    yaourt-upgrade(){
        sudo apt-get upgrade
    }
    yaourt(){
        case $1 in
            -R)
                yaourt-remove $2
                ;;
            -Syu)
                yaourt-upgrade
                ;;
            *)
                yaourt-install $1
        esac
    }
    alias get='sudo apt-get install'
fi

output-list() {
    xrandr --current | grep connected | grep -v disconnected | awk '{print $1}'
}

output-list-all() {
    xrandr --current | grep connected | awk '{print $1}'
}

output-dual() {
    primary=$1
    secondary=$2
    xrandr --output $primary --primary --left-of $secondary --output $secondary --auto
}
_outputs(){
    _arguments '1: :->primary' '2: :->secondary'
    case $state in
        primary)
            _arguments "1: :($(output-list))"
            ;;
        secondary)
            compadd "$@" $(output-list | grep -v $words[2])
            ;;
    esac
}
compdef _outputs output-dual

output-close() {
    xrandr --output $1 --off
}
_output(){
    _arguments ":::($(output-list))"
}
compdef _output output-close

output-switch() {
    xrandr --output $1 --primary --auto
}
_output_disconnected() {
    _arguments ":::($(output-list))"
}
compdef _output_disconnected output-switch

output-reset() {
    xrandr --auto
}

output-classic() {
    xrandr --output $1 --mode 640x480
}

output-brightness() {
    xrandr --output $1 --brightness "0.$2"
}
compdef _output output-brightness

output-rotate() {
    xrandr --output $1 --rotate $2
}

_output_rotate(){
    _arguments '1: :->output' '2: :->orientation'
    case $state in
        output)
            _arguments "1: :($(output-list))"
            ;;
        orientation)
			_arguments "2: :(left right normal)"
            ;;
    esac
}

compdef _output_rotate output-rotate

upsidedown(){
    LD_PRELOAD=/usr/lib/i386-linux-gnu/libv4l/v4l1compat.so $*
}

alias take-breaks='zz xwrits breaktime=:30 typetime=20 +lock'

swap-caps-esc() {
    [[ -n $(xmodmap -pk | awk '$1 == 66 && $3 == "(Escape)"') ]] || xmodmap ~/.Xmodmap
}

kbd-backlight() {
    sudo bash -c 'echo 0 > /sys/class/leds/smc::kbd_backlight/brightness'
}

brightness() {
    sudo bash -c "echo $1 > /sys/class/backlight/mba6x_backlight/brightness"
}

alias super-caps='xcape -e "Control_L=Escape;Shift_R=Escape"'

alias smart-touch='syndaemon -Kdi 1'

mem-available() {
    awk '$1 == "MemAvailable:" { print $2 * 1024 }' /proc/meminfo | numfmt --to iec
}

mba-backlight() {
    if [ -z "$1" ]; then
        cat /sys/class/backlight/mba6x_backlight/brightness
    else
        sudo sh -c "echo $1 > /sys/class/backlight/mba6x_backlight/brightness"
    fi
}

mba-kbd-backlight() {
    sudo sh -c 'echo 0 > /sys/class/leds/smc::kbd_backlight/brightness'
}

alias xev-simple="xev | grep -A2 --line-buffered '^KeyRelease' | sed -n '/keycode /s/^.*keycode \([0-9]*\).* (.*, \(.*\)).*$/\1 \2/p'"

alias audio-hdmi='pacmd set-card-profile 0 output:hdmi-stereo+input:analog-stereo'
alias audio-laptop='pacmd set-card-profile 0 output:analog-stereo+input:analog-stereo'

start-vncserver(){
    cookie=$(mktemp)
    xvfb-run -f "$cookie" -s '-screen 0 1024x768x24' -n 3 sh ~/.xinitrc &
    x11vnc -auth "$cookie" -display :3
}

mount-vfat() {
    sudo mount -t vfat $1 $2 -o uid=$UID,gid=$GID,iocharset=utf8
}

renew() {
    sudo dhclient -v -r wlan0
    sudo dhclient -v wlan0
}

use-swap() {
    sudo fallocate -l ${1:-3}G /swapfile
    sudo mkswap /swapfile
    sudo swapon /swapfile
}

wakeup-time() {
    grep Awak /var/log/pm-suspend.log | tail -1
}

kbd-remap() {
    xmodmap ~/.Xmodmap-remap
}

kbd-unmap() {
    xmodmap ~/.Xmodmap-restore
}

kbd-remap-hhkb() {
    xmodmap ~/.Xmodmap-remap-hhkb
}

kbd-unmap-hhkb() {
    xmodmap ~/.Xmodmap-restore-hhkb
}

kbd-dump() {
    xmodmap -pke >! ~/.xmodmap-dump
}

kbd-restore() {
    xmodmap ~/.xmodmap-dump
}

alias soft-uptime='date -d@$(stat --printf="%Y" /proc/1) +%Y-%m-%d\ %H:%M:%S'

cycle-count() {
  ioreg -l | grep '"CycleCount" =' | grep -oE \\d+
}
