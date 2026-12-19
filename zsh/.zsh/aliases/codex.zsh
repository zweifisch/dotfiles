codex-current() {
  if [ -L "$HOME/.codex" ]; then
    readlink "$HOME/.codex"
  else
    echo "~/.codex is not a symlink"
  fi
}

codex-use() {
  target="$1"

  if [ ! -d "$HOME/.codex-$target" ]; then
    echo "Config ~/.codex-$target does not exist"
    return 1
  fi

  ln -nsf "$HOME/.codex-$target" "$HOME/.codex"

  echo "Switched Codex to: $target"
  codex-current
}

codex-init-account() {
  name="$1"

  if [ -z "$name" ]; then
    echo "Usage: codex-init-account <name>"
    return 1
  fi

  mkdir -p "$HOME/.codex-$name"

  echo "Login will store credentials in ~/.codex-$name"
  ln -sfn "$HOME/.codex-$name" "$HOME/.codex"

  codex login
}
