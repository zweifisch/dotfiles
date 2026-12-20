;;; zf-programming.el --- Language tools -*- lexical-binding: t; -*-

(require 'treesit)
(use-package yasnippet :ensure t :config (yas-global-mode 1))
(use-package flycheck :ensure t :commands flycheck-mode)
(use-package go-mode :ensure t :defer t
  :config
  (evil-define-key 'normal godoc-mode-map "q" #'quit-window "g?" #'describe-mode))
(use-package rust-mode :ensure t :defer t)
(use-package cargo :ensure t :hook ((rust-mode rust-ts-mode) . cargo-minor-mode))
(use-package elixir-mode :ensure t :defer t)
(use-package typescript-mode :ensure t :defer t)
(setenv "WORKON_HOME" "/opt/homebrew/anaconda3/envs")
(setq typescript-ts-mode-indent-offset 2 js-indent-level 2)

;; Prefer native modes only where the matching parser is installed.
(dolist (entry '((go go-mode go-ts-mode)
                 (rust rust-mode rust-ts-mode)
                 (python python-mode python-ts-mode)
                 (typescript typescript-mode typescript-ts-mode)
                 (javascript js-mode js-ts-mode)
                 (json js-json-mode json-ts-mode)
                 (json json-mode json-ts-mode)
                 (elixir elixir-mode elixir-ts-mode)))
  (when (and (fboundp (nth 2 entry)) (treesit-ready-p (car entry) t))
    (add-to-list 'major-mode-remap-alist (cons (nth 1 entry) (nth 2 entry)))))
(when (and (treesit-ready-p 'tsx t) (fboundp 'tsx-ts-mode))
  (add-to-list 'auto-mode-alist '("\\.tsx\\'" . tsx-ts-mode)))
(add-to-list 'auto-mode-alist '("\\.[cm]?js\\'" . js-mode))

(let ((tools (expand-file-name "~/.local/share/emacs-tools/node_modules/.bin")))
  (when (file-directory-p tools)
    (add-to-list 'exec-path tools t)
    (setenv "PATH" (concat (getenv "PATH") path-separator tools))))

(defun zf/go-before-save ()
  "Use gopls for imports and formatting in managed buffers."
  (when (eglot-managed-p)
    ;; The interactive Eglot command signals when imports are already clean.
    (when (eglot-code-actions (point-min) (point-max) "source.organizeImports")
      (eglot-code-action-organize-imports (point-min) (point-max)))
    (eglot-format-buffer)))

(defun zf/eglot-start ()
  "Start a local language server for a file when available."
  (when (and buffer-file-name
             (not (derived-mode-p 'js-json-mode 'json-ts-mode))
             (not (file-remote-p buffer-file-name))
             (executable-find
              (pcase major-mode
                ((or 'go-mode 'go-ts-mode) "gopls")
                ((or 'rust-mode 'rust-ts-mode) "rust-analyzer")
                ((or 'python-mode 'python-ts-mode) "pyright-langserver")
                ((or 'elixir-mode 'elixir-ts-mode)
                 (expand-file-name "~/.elixir-ls/release/language_server.sh"))
                (_ "typescript-language-server"))))
    (eglot-ensure)))

(use-package eglot
  :ensure nil
  :hook ((go-mode go-ts-mode rust-mode rust-ts-mode python-mode python-ts-mode
          typescript-mode typescript-ts-mode tsx-ts-mode js-mode js-ts-mode
          elixir-mode elixir-ts-mode) . zf/eglot-start)
  :custom (eglot-autoshutdown t)
  :config
  (add-to-list 'eglot-server-programs
               '((python-mode python-ts-mode) . ("pyright-langserver" "--stdio")))
  (add-to-list 'eglot-server-programs
               (cons '(elixir-mode elixir-ts-mode)
                     (list (expand-file-name "~/.elixir-ls/release/language_server.sh"))))
  (evil-define-key 'normal eglot-mode-map
    "gd" #'xref-find-definitions "gD" #'xref-find-definitions-other-window
    "gr" #'xref-find-references "gb" #'xref-go-back
    "gh" #'eldoc-doc-buffer "K" #'eldoc-doc-buffer))

(dolist (hook '(go-mode-hook go-ts-mode-hook))
  (add-hook hook (lambda () (add-hook 'before-save-hook #'zf/go-before-save nil t))))
(with-eval-after-load 'python
  (evil-define-key 'normal python-ts-mode-map "gs" #'python-shell-switch-to-shell))

(provide 'zf-programming)
