zellij-theme() {
    if command -v zellij > /dev/null; then
        zellij action set-$1-theme 2> /dev/null
    fi
}

dark-theme() {
    ln -nsf ~/.tmux-solarized-dark.conf ~/.tmux-solarized.conf
    ln -nsf ~/.vim-theme-dark ~/.vim-theme
    ln -nsf ~/.Xresources.d/solarized-dark ~/.Xresources-theme
    tmux source ~/.tmux-solarized.conf
    xrdb ~/.Xresources
    zellij-theme dark
}

light-theme() {
    ln -nsf ~/.tmux-solarized-light.conf ~/.tmux-solarized.conf
    ln -nsf ~/.vim-theme-light ~/.vim-theme
    ln -nsf ~/.Xresources.d/solarized-light ~/.Xresources-theme
    tmux source ~/.tmux-solarized.conf
    xrdb ~/.Xresources
    zellij-theme light
}

dark() {
  ln -nsf ~/.tmux-solarized-dark.conf ~/.tmux-solarized.conf
  ln -nsf ~/.vim-theme-dark ~/.vim-theme
  tmux source-file ~/.tmux-solarized-dark.conf
  gsed -i --follow-symlinks 's/light/dark/' ~/.alacritty.toml
  zellij-theme dark
}

light() {
  ln -nsf ~/.tmux-solarized-light.conf ~/.tmux-solarized.conf
  ln -nsf ~/.vim-theme-light ~/.vim-theme
  tmux source-file ~/.tmux-solarized-light.conf
  gsed -i --follow-symlinks 's/dark/light/' ~/.alacritty.toml
  zellij-theme light
}
