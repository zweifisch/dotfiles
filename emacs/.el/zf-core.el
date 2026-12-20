;;; zf-core.el --- Personal core configuration -*- lexical-binding: t; -*-

(blink-cursor-mode -1)

(setq initial-scratch-message ""
      inhibit-startup-message t
      visible-bell nil)

(global-auto-revert-mode t)

;; (global-hl-line-mode)

(menu-bar-mode -1)
(when (fboundp 'tool-bar-mode)
  (tool-bar-mode -1))
(when (fboundp 'scroll-bar-mode)
  (scroll-bar-mode -1))

(set-face-attribute 'default nil :height 110)

;; Keep recovery files private and outside the dotfiles checkout.
(let ((dir (expand-file-name "~/.emacs-recovery/")))
  (unless (file-directory-p dir)
    (make-directory dir))
  (unless (eq (file-modes dir) #o700) (set-file-modes dir #o700))
  (setq backup-directory-alist `(("." . ,dir))
        auto-save-file-name-transforms `((".*" ,dir t))
        auto-save-list-file-prefix (expand-file-name ".saves-" dir)))

(require 'uniquify)
(setq uniquify-buffer-name-style 'forward)

(save-place-mode 1)

(show-paren-mode 1)
(setq-default tab-width 4)
(setq-default indent-tabs-mode nil)
(setq x-select-enable-clipboard t
      x-select-enable-primary t
      save-interprogram-paste-before-kill t
      apropos-do-all t
      mouse-yank-at-point t
      save-place-file (concat user-emacs-directory "places"))

; (add-hook 'before-save-hook 'delete-trailing-whitespace)

(provide 'zf-core)
