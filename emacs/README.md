# Emacs

The active ~/.emacs symlink points at this directory's .emacs. It loads
the zf-* modules from .el and reads the optional local-conf.el last.
Keep .emacs.d/elpa, tree-sitter binaries and custom.el machine-local.

## Navigation

| Keys | Action |
| --- | --- |
| C-s | Search lines with Consult |
| C-x b | Switch buffers |
| C-x C-f / C-x 4 f | Open a file in this window / another window |
| C-a f | Open a file in another window, starting in the shell's working directory when in vterm |
| C-. | Run an Embark action |
| Visual RET | Paste and execute the selection in a visible vterm on this frame. Choose a target if several are visible. |
| \| f / \| F | Find a project file / any file |
| \| b / \| B | Switch project buffers / all buffers |
| \| r / \| R | Recent project files / all recent files |
| \| g / \| G | Project search / ripgrep |
| \| v | Resume an open project or Perspective workspace |
| \| V / C-a c | Choose from saved projects and open or restore a workspace |
| \| e / \| E | Project / global shpool picker |
| C-a e / C-a E | Open the corresponding picker in a popup |
| gd / gD / gr / gb | Definition / other window / references / back in Eglot |
| gh / K | Show documentation in Eglot |

Use M-x zf/github-prs to select and view or check out a PR.
Helm remains available on demand for shpool and Dash. Project navigation
uses project.el, which keeps its own list of known projects.

## Local dependencies

Emacs 29.3 and 31.1 are tested. The Mac app is in ~/Applications/Emacs-31.app.
The emacs and emacsclient launchers in ~/.local/bin point to that app.
Emacs 29 remains in /Applications/Emacs.app.

Tree-sitter grammars live in ~/.emacs.d/tree-sitter. The tested set covers
go, gomod, python, typescript, tsx, javascript, jsdoc, json, rust, elixir
and heex. Elixir uses elixir-mode on Emacs 29. Eglot needs gopls,
rust-analyzer, pyright-langserver, typescript-language-server and the
ElixirLS script configured in .el/zf-programming.el. The Node tools are
installed separately under ~/.local/share/emacs-tools. Use M-x eglot-events-buffer
to inspect a connected server. Go imports and formatting run on save
when gopls manages the buffer.

## Smoke tests

Run from the dotfiles root with the local packages installed.

```sh
emacs -Q --batch -l ~/.emacs -l emacs/smoke-test.el -f ert-run-tests-batch-and-exit
```
