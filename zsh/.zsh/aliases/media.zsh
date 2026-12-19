alias leiser='amixer -q -c 0 sset Master 5%- unmute'
alias lauter='amixer -q -c 0 sset Master 5%+ unmute'

alias total-play-time='bc <<< "$(find -name "*.mp3" -print0 | xargs -0 mp3info -p "%S\n" | paste -sd+ | bc) / 60" '

alias nb='newsbeuter'
alias pb='podbeuter'

view-tex(){
    xelatex "$1" && mupdf "${1%.*}.pdf"
}

alias play2='mplayer -ao alsa:device=hw=2.0'
alias mpv='VDPAU_DRIVER=va_gl mpv'
alias play='mpv'
alias play-shuffle='mpv --shuffle --playlist <(find "$(pwd)" -name "*.mp3")'

# A shortcut function that simplifies usage of xclip.
# - Accepts input from either stdin (pipe), or params.
# ------------------------------------------------
cb() {
  local _scs_col="\e[0;32m"; local _wrn_col='\e[1;31m'; local _trn_col='\e[0;33m'
  # Check that xclip is installed.
  if ! type xclip > /dev/null 2>&1; then
    echo -e "$_wrn_col""You must have the 'xclip' program installed.\e[0m"
  # Check user is not root (root doesn't have access to user xorg server)
  elif [[ "$USER" == "root" ]]; then
    echo -e "$_wrn_col""Must be regular user (not root) to copy a file to the clipboard.\e[0m"
  else
    # If no tty, data should be available on stdin
    if ! [[ "$( tty )" == /dev/* ]]; then
      input="$(< /dev/stdin)"
    # Else, fetch input from params
    else
      input="$*"
    fi
    if [ -z "$input" ]; then  # If no input, print usage message.
      echo "Copies a string or the contents of a file to the clipboard."
      echo "Usage: cb <string or file>"
      echo "       echo <string or file> | cb"
    else
      # Copy input to clipboard
      echo -n "$input" | xclip -selection c
      # Truncate text for status
      if [ ${#input} -gt 80 ]; then input="$(echo $input | cut -c1-80)$_trn_col...\e[0m"; fi
      # Print status.
      echo -e "$_scs_col""Copied to clipboard:\e[0m $input"
    fi
  fi
}

duration(){
    ffprobe "$1" 2>&1 | grep -i duration
}

shot(){
    mplayer -vo jpeg -frames 2 tv:// &> /dev/null
    rm -f 00000001.jpg
    img="$(rename-after-time 00000002.jpg)"
    if [ -n "$1" ]; then
        mv "$img" "$1"
        img="$1/$img"
    fi
    echo "$img"
}

pdf-compress(){
    gs -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 -dPDFSETTINGS=/screen -dNOPAUSE -dQUIET -dBATCH -sOutputFile=$2 $1
}

pdf-concat(){
    for pdf in $*; do
        pdf2ps $pdf
    done
    rm merged.ps
    cat *.ps > merged.ps
    ps2pdf merged.ps
}

qr() {
    content="$1"
    if [ -z "$content" ]; then
        content="$(xclip -o)"
    fi
    if [ -n "$content" ]; then
        # qrencode -t UTF8 "$content"
        qrencode -t png "$content" -o - -s 6 | display
    else
        echo empty input
    fi
}

alias qr-decode='zbarimg --raw ~/.screencapture 2>&1 | head -1'

cb-ls-targets() {
    xclip -selection clipboard -t TARGETS -o
}

cb-get-content() {
    xclip -selection clipboard -t $1 -o
}

_cb-get-content()
{
    _arguments ":::($(cb-ls-targets))"
}
compdef _cb-get-content cb-get-content

color-of-image (){
    convert $1 -format %c -depth 8 histogram:info:- | sort -nr
}

color-show (){
    convert -size 1x1 xc:black -fill $1  \
        -draw 'point 0,0' \
        -scale 50x50 png:- | display -backdrop
}

color-extract () {
    colors=$(convert $1 -format %c -depth 8 histogram:info:- | sort -nr | head -${2:-10} |\
        sed "s/.*\(#.*\) .*/-gravity center label:'\1' xc:'\1'/")
    eval $(echo 'convert -size 60x60 -font Courier '$colors' +append png:-' | tr "\\n" " ")
}

color-extract-anno () {
    colors=$(convert $1 -format %c -depth 8 histogram:info:- | sort -nr | head -${2:-10} |\
        sed "s/.*\(#.*\) .*/\1/")
    eval $(echo 'convert -size 80x80 '$(echo $colors | sed "s/.*/xc:'\0'/")' +append /tmp/colors.png' | tr "\\n" " ")
    eval $(echo 'convert -size 80x20 -gravity center -font Courier '$(echo $colors | sed "s/.*/label:'\0'/")' +append /tmp/labels.png' | tr "\\n" " ")
    convert -append /tmp/colors.png /tmp/labels.png png:-
}

qiv-last() {
    count=${1:-1}
    ls -t | head -$count | qiv --fullscreen -i --file -
}

last-shot() {
    count=${1:-1}
    ls -t $HOME/.screenshots/* | head -$count
}

view-last-shot() {
    count=${1:-1}
    ls -t $HOME/.screenshots/* | head -$count | qiv --fullscreen -i --file -
    # ls -t $HOME/.screenshots/* | head -$count | feh --filelist -
}

get-m4a(){
    curl -sL $1 | sed -n "/\.m4a/p" | sed 's/[^"]*"//' | sed 's/"//'
}

to-image() {
  convert -background 'rgb(28,27,33)' -fill 'rgb(236,224,195)' -font PingFang-SC-Thin -size 1200x -pointsize 64 \
    -interline-spacing 64 \
    -border 80x64 -bordercolor 'rgb(28,27,33)' \
    caption:"$1" \
    out.png
}

cpimg() {
  if [[ ! -f "$1" ]]; then
    echo "File does not exist: $1"
    return 1
  fi

  osascript -e 'set the clipboard to (read (POSIX file "'"$1"'") as picture)'

  if [[ $? -eq 0 ]]; then
    echo "Image copied to clipboard successfully!"
  else
    echo "Failed to copy image to clipboard."
  fi
}

transcribe() {
  base_name=$(basename "$1" | sed 's/\.[^.]*$//')
  ffmpeg -i $1 -vn -acodec pcm_s16le -ar 16000 -ac 1 "${base_name}.wav"
  GGML_METAL_PATH_RESOURCES="$(brew --prefix whisper-cpp)/share/whisper-cpp" whisper-cpp -osrt -f "${base_name}.wav" -m ~/Downloads/ggml-model-whisper-medium.en-q5_0.bin
}
