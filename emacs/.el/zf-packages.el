;;; zf-packages.el --- Personal packages configuration -*- lexical-binding: t; -*-

(use-package markdown-mode
  :ensure t
  :commands (markdown-mode gfm-mode)
  :mode (("README\\.md\\'" . gfm-mode)
         ("\\.md\\'" . markdown-mode)
         ("\\.wiki$" . markdown-mode))
  :config
  (setq markdown-fontify-code-blocks-natively t)
  :bind (:map markdown-mode-map
              ("C-c C-c" . zf/exec-line-as-sh-fenced))
  :init
  (setq markdown-command "multimarkdown"))

; (use-package help-fns+ :ensure t)
; python
(evil-define-key 'normal python-mode-map
  "gs" 'python-shell-switch-to-shell)

; shell
(add-hook 'shell-mode-hook 'ansi-color-for-comint-mode-on)

(setq-default truncate-lines t)

(use-package exec-path-from-shell :ensure t)
;; (add-to-list 'exec-path-from-shell-variables "GOPATH")
(when (or (daemonp) (display-graphic-p))
  (exec-path-from-shell-initialize))

(defun eval-print-last-sexp-comment ()
  (interactive)
  (move-beginning-of-line nil)
  (unless (eobp)
    (kill-line))
  (eval-print-last-sexp)
  (sit-for .01)
  (forward-line -2)
  (kill-line)
  (comment-region (line-beginning-position) (line-end-position)))

(defun cider-eval-print-last-sexp-comment ()
  (interactive)
  (move-beginning-of-line nil)
  (unless (eobp)
    (kill-line))
  (cider-eval-print-last-sexp)
  (sit-for .01)
  (comment-region (line-beginning-position) (line-end-position)))

(use-package cider
  :ensure t
  :defer t
  :config (progn
            (evil-define-key 'normal cider-mode-map
              "gd" 'cider-find-var
              "gn" 'cider-find-ns
              "gb" 'cider-pop-back
              (kbd "RET") 'cider-eval-last-sexp)
            (evil-define-key 'normal cider-mode-map
              (kbd "<C-return>") 'cider-eval-print-last-sexp-comment)
            (setq nrepl-hide-special-buffers t
                  cider-pprint-fn 'puget
                  cider-repl-pop-to-buffer-on-connect nil
                  cider-popup-stacktraces t
                  cider-repl-use-pretty-printing t
                  cider-repl-popup-stacktraces t)))

(use-package paredit
  :ensure t
  :config (progn (add-hook 'emacs-lisp-mode-hook 'paredit-mode)
                 (add-hook 'scheme-mode-hook 'paredit-mode)))

; (use-package clj-refactor :ensure t)
(use-package rainbow-delimiters :ensure t)

(defun my-clojure-mode-hook ()
  (paredit-mode)
  (rainbow-delimiters-mode)
  (clj-refactor-mode 1)
  (yas-minor-mode 1) ; for adding require/use/import statements
  ;; This choice of keybinding leaves cider-macroexpand-1 unbound
  (cljr-add-keybindings-with-prefix "C-c C-m"))

(use-package clojure-mode
  :ensure t :defer t
  :config (progn
            (add-hook 'clojure-mode-hook 'my-clojure-mode-hook)))

(evil-define-key 'normal paredit-mode-map
  "D" 'paredit-kill
  ;; "dd" 'paredit-kill-sexps-on-whole-line
  "gh" 'paredit-backward
  "gj" 'paredit-forward-up
  "gk" 'paredit-backward-up
  "gl" 'paredit-forward

  "w(" 'paredit-wrap-round
  "w[" 'paredit-wrap-square
  "w{" 'paredit-wrap-curly
  "w<" 'paredit-wrap-angled
  "wh" 'paredit-forward-barf-sexp
  "wl" 'paredit-forward-slurp-sexp
  "wH" 'paredit-splice-sexp-killing-backward
  "ww" 'paredit-wrap-round
  "wu" 'paredit-splice-sexp

  ;; "J" 'paredit-join-sexps
  "ws" 'paredit-split-sexp)

;; elisp
(evil-define-key 'normal emacs-lisp-mode-map
  (kbd "RET") 'eval-last-sexp)

(evil-define-key 'normal emacs-lisp-mode-map
    (kbd "<C-return>") 'eval-print-last-sexp-comment)

; magit
(use-package magit
  :ensure t
  :defer t
  :config
  (progn
    (setq magit-push-always-verify nil)
    (setq magit-revert-buffers t)))
(eval-after-load "magit"
  '(progn (define-key magit-mode-map (kbd "M-h") nil)))
(evil-set-initial-state 'magit-mode 'emacs)
(evil-set-initial-state 'magit-popup-mode 'emacs)
(evil-set-initial-state 'magit-refs-mode 'emacs)
(evil-set-initial-state 'magit-revision-mode 'emacs)

; elixir
;; (use-package alchemist
;;   :ensure t)

;; (use-package elixir-mode
;;   :ensure t)

;; (add-hook 'elixir-mode-hook
;;           (lambda ()
;;             (add-hook 'before-save-hook #'elixir-format nil t)))

                                        ; global evil key

(define-key evil-normal-state-map "H" 'zf/project-other-buffer)
;; (define-key evil-normal-state-map "H" 'previous-buffer)
;; (define-key evil-normal-state-map "L" 'next-buffer)

(setq evil-default-cursor '("DodgerBlue1" box)
      evil-normal-state-cursor '("gray" box)
      evil-emacs-state-cursor '("pink" box)
      evil-motion-state-cursor '("SeaGreen1" box)
      evil-insert-state-cursor '("white" bar)
      evil-visual-state-cursor '("white" hbar)
      evil-replace-state-cursor '("orange" hbar))

(global-set-key (kbd "RET") 'newline-and-indent)
(define-key minibuffer-local-map (kbd "C-w") 'backward-kill-word)

(define-key evil-normal-state-map "Y" (kbd "y$"))

(autoload 'dired-jump "dired-x"
  "Jump to Dired buffer corresponding to current buffer." t)
(define-key evil-normal-state-map "-" 'dired-jump)
(evil-define-key 'normal dired-mode-map "-" 'dired-up-directory)
(add-hook 'dired-mode-hook 'auto-revert-mode)
;; (setq dired-isearch-filenames t)
(setq dired-dwim-target t)

(use-package coffee-mode
  :ensure t
  :config (evil-define-key 'visual coffee-mode-map "r" 'coffee-compile-region))
;; (setq coffee-indent-tabs-mode t)

(use-package web-mode
  :mode (("\\.tsx$" . web-mode)
         ("\\.vue\\'" . web-mode))
  :ensure t
  :init
  (add-hook 'web-mode-hook 'variable-pitch-mode)
  ;; (add-hook 'web-mode-hook 'prettier-js-mode)
  (add-hook 'web-mode-hook (lambda () (setq web-mode-markup-indent-offset 2
                                            web-mode-code-indent-offset 2))))

(add-to-list 'auto-mode-alist '("\\.tsx\\'" . web-mode))
(add-to-list 'auto-mode-alist '("\\.vue\\'" . web-mode))

(setq css-indent-offset 2)

(add-to-list 'auto-mode-alist '("\\.acss\\'" . css-mode))

(add-hook 'web-mode-hook
          (lambda ()
            (if (equal web-mode-content-type "javascript")
                (web-mode-set-content-type "jsx"))))

(evil-define-key 'normal web-mode-map
  (kbd "%") 'web-mode-navigate
  (kbd "SPC") 'web-mode-fold-or-unfold)

;; (use-package vue-mode :ensure t)

(display-time-mode 1)

(setq-default TeX-engine 'xetex)

(setq custom-file "~/.emacs.d/custom.el")
(load custom-file t)

(use-package volatile-highlights :ensure t
  :config (volatile-highlights-mode 1))

(use-package perspective
  :ensure t
  :init (persp-mode)
  :custom
  (persp-mode-prefix-key (kbd "C-c M-p"))
  ;; :bind (("M-l" . persp-next)
         ;; ("M-h" . persp-prev))
  )

(global-set-key (kbd "M-/") 'hippie-expand)

(global-set-key (kbd "C-r") 'isearch-backward-regexp)
(global-set-key (kbd "C-M-s") 'isearch-forward)
(global-set-key (kbd "C-M-r") 'isearch-backward)

(global-set-key (kbd "C-+") 'text-scale-increase)
(global-set-key (kbd "C--") 'text-scale-decrease)

(global-set-key (kbd "M-l") 'windmove-swap-states-right)
(global-set-key (kbd "M-h") 'windmove-swap-states-left)

;; (use-package deft
;;   :ensure t
;;   :config (setq deft-extension "org"
;;                 deft-directory org-directory
;;                 deft-text-mode 'org-mode
;;                 deft-use-filename-as-title t))
;; (evil-set-initial-state 'deft-mode 'emacs)

(use-package org :ensure t
  :bind (:map org-mode-map
              ("M-h" . nil)
              ("C-a" . nil)
              ("M-n" . 'outline-next-visible-heading)
              ("M-p" . 'outline-previous-visible-heading)))

(defun eshell/x ()
    (delete-window)
    (eshell/exit))

(defun my-eshell-mode-hook ()
  (rename-uniquely)
  (define-key eshell-mode-map (kbd "C-a") nil)
  (define-key eshell-mode-map
    (kbd "M-p")
    'consult-history)
  (evil-define-key 'normal eshell-mode-map "^" 'eshell-bol))
(add-hook 'eshell-mode-hook 'my-eshell-mode-hook)

(add-hook 'haskell-mode-hook 'haskell-doc-mode)
(add-hook 'haskell-mode-hook 'haskell-indentation-mode)
(add-hook 'haskell-mode-hook 'interactive-haskell-mode)
(add-hook 'haskell-mode-hook 'haskell-decl-scan-mode)

(setq haskell-process-type 'stack-ghci)
(setq haskell-process-path-ghci "stack")
(setq haskell-process-args-ghci "ghci")

(eval-after-load "haskell-interactive-mode"
  '(progn
     (define-key haskell-interactive-mode-map (kbd "C-a") nil)
     (evil-define-key 'normal haskell-interactive-mode-map "^" 'haskell-interactive-mode-beginning)))

(use-package hindent :ensure t)
(add-hook 'haskell-mode-hook #'hindent-mode)

(use-package flycheck-haskell :ensure t)

(add-hook 'haskell-mode-hook 'flycheck-mode)
(add-hook 'flycheck-mode-hook 'flycheck-haskell-configure)

(evil-set-initial-state 'image-mode 'emacs)
(evil-set-initial-state 'process-menu-mode 'emacs)
(evil-set-initial-state 'xref--xref-buffer-mode 'emacs)

(setq doc-view-resolution 200)

(use-package dictionary :ensure t)

; (use-package list-processes+ :ensure t)

(use-package elnode :ensure t :defer t)

;; (use-package symon :ensure t)
;; (symon-mode)

;; (use-package discover :ensure t)
;; (global-discover-mode t)

(use-package winner
  :ensure t
  :config (winner-mode))

(use-package cypher-mode :ensure t :defer t)

(use-package yaml-mode :ensure t :defer t)
; (use-package jade-mode :ensure t)
; (use-package stylus-mode :ensure t)

(use-package paradox :ensure t :defer t)

(let ((load-prefer-newer t))
  (require 'org-conf))
; (require 'mu4e-conf)
; (require 'scheme-conf)
(require 'theme-conf)
(require 'shell-switch)
;; (require 'shell-conf)
(require 'misc-conf)
(require 'eww-conf)
(require 'npm-scripts)

; (define-key doc-view-mode-map (kbd "j") 'doc-view-next-line-or-next-page)
; (define-key doc-view-mode-map (kbd "k") 'doc-view-previous-line-or-previous-page)

; (require 'cfdg-mode)

(require 'kotlin-mode)
(add-to-list 'auto-mode-alist '("\\.kt\\'" . kotlin-mode))

(use-package android-mode :ensure t :defer t)

(use-package gradle-mode :ensure t
  :config (progn
            (add-to-list 'auto-mode-alist '("\\.gradle\\'" . groovy-mode))))

(use-package groovy-mode :ensure t)

(setq tramp-default-method "ssh")
(setq tramp-default-user "root")

(eval-after-load 'tramp '(setenv "SHELL" "/bin/bash"))

;; (use-package haxe-mode :ensure t)

(use-package tuareg :ensure t :defer t)

; (use-package clojure-cheatsheet :ensure t)

(use-package circe :ensure t :defer t)

;; (use-package swiper :ensure t)

;; (global-set-key "\C-s" 'swiper)

;; (use-package zone
;;   :config (zone-when-idle 120))

(use-package popwin :ensure t)
(popwin-mode 1)

;; (use-package 4clojure :ensure t)

(global-set-key (kbd "C-x C-l") 'list-processes)

(use-package helm-dash :ensure t :commands helm-dash)

(setq helm-dash-common-docsets '("Redis" "Clojure" "Python 3" "Java"))

(global-set-key (kbd "C-x C-d") 'helm-dash)

(global-set-key (kbd "C-c C-p C-&") 'project-async-shell-command)
(global-set-key (kbd "C-c C-p") nil)

(use-package xkcd :ensure t :defer t)

(use-package sml-mode :ensure t)

(use-package aggressive-indent :ensure t)

;; (add-hook 'emacs-lisp-mode-hook #'aggressive-indent-mode)
(add-hook 'clojure-mode-hook #'aggressive-indent-mode)
;; (add-hook 'scheme-mode-hook #'aggressive-indent-mode)

(global-set-key (kbd "C-x C-f") 'dictionary-lookup-definition)

(use-package sx :ensure t :defer t)

(use-package foreman-mode :ensure t)
(evil-set-initial-state 'foreman-mode 'emacs)
(global-set-key (kbd "C-x C-p") 'foreman)

(use-package graphviz-dot-mode :ensure t)
(define-key graphviz-dot-mode-map (kbd "C-c C-c") 'graphviz-dot-preview)

(use-package emmet-mode :ensure t)
(add-hook 'sgml-mode-hook 'emmet-mode)
(add-hook 'css-mode-hook 'emmet-mode)
(add-hook 'web-mode-hook 'emmet-mode)

(use-package lfe-mode :ensure t)

(add-hook 'edebug-mode-hook (lambda ()
                                (if edebug-mode
                                    (evil-emacs-state)
                                  (evil-normal-state))))

(use-package avy :ensure t)

(use-package ranger :ensure t :defer t)

(use-package enlive :ensure t)

(require 'bing-dict)

(use-package litable :ensure t :defer t)

;; (use-package mediawiki :ensure t)

(use-package nginx-mode :ensure t :defer t)

(use-package ruby-mode :ensure t)
(add-to-list 'auto-mode-alist '("\\.cr\\'" . ruby-mode))

(use-package page-break-lines :ensure t)
(global-page-break-lines-mode)

(use-package nim-mode :ensure t :defer t)


(evil-set-initial-state 'epa-key-list-mode 'emacs)

(use-package shell-pop :ensure t)

(use-package term
  :config
  (evil-set-initial-state 'term-mode 'emacs)
  :bind (:map term-raw-map
              ("M-h" . nil)
              ("M-l" . nil)
              ("M-x" . nil)
              ("C-a" . nil)
              ("C-t" . nil)))

(use-package slime :ensure t :defer t)

(use-package multi-term :ensure t
  :config
  (setq multi-term-program "/bin/zsh"))


(add-to-list 'comint-preoutput-filter-functions
             (lambda (output)
               (replace-regexp-in-string "\\[0G" "" output)))

(evil-set-initial-state 'comint-mode 'normal)

(use-package extempore-mode :ensure t :defer t)

(use-package fsharp-mode :ensure t :defer t)

(use-package toml-mode :ensure t)

(use-package merlin :ensure t
  :config (progn
            (add-hook 'tuareg-mode-hook 'merlin-mode t)
            (add-hook 'caml-mode-hook 'merlin-mode t)
            (setq merlin-use-auto-complete-mode 'easy)
            (setq merlin-command 'opam)))

(use-package image+ :ensure t)

(eval-after-load 'image+ '(imagex-auto-adjust-mode 1))

(use-package processing-mode :ensure t
  :config (progn
            (setq processing-location "~/.processing/processing-java")
            (setq processing-application-dir "~/.processing")
            (setq processing-sketchbook-dir "~/sketchbook"))
  :bind (:map processing-mode-map
              ("C-c C-c" . processing-sketch-run)))

(setq dictionary-server "localhost")

(use-package youdao-dictionary :ensure t)

(use-package ponylang-mode :ensure t :defer t)

(use-package ob-async :ensure t)

(use-package puppet-mode :ensure t :defer t)

(defun insert-image-from-url ()
  (interactive)
  (let* ((path (read-string "url: " (car kill-ring)))
         (basename (concat "images/" (md5 path) "." (file-name-extension path)))
         (img (expand-file-name basename
               (file-name-directory buffer-file-name))))
    (unless (file-exists-p img)
      (url-copy-file path img))
    (insert (concat "[[file:" basename "]]"))
    (org-display-inline-images)))

(defun get-content-from-clipboard (format)
   (with-current-buffer (get-buffer-create "*clipboard*")
     (erase-buffer)
     (call-process "xclip" nil t nil "-selection" "clipboard" "-t" format "-o")
     (current-buffer)))

(defun insert-image-from-clipboard (folder mime ext)
  (let* ((dirname (file-name-directory buffer-file-name))
         (imagename
          (with-current-buffer (get-content-from-clipboard mime)
            (let ((filename (format "%s/%s.%s" folder (md5 (current-buffer) nil nil 'no-conversion) ext)))
              (write-region nil nil (format "%s/%s" dirname filename))
              filename))))
    (insert (format "[[file:%s]]" imagename))
    (org-display-inline-images)))

(defun insert-image-from-clipbarod-as-jpeg ()
  (interactive)
  (insert-image-from-clipboard "images" "image/jpeg" "jpg"))

(defun insert-image-from-clipbarod-as-png ()
  (interactive)
  (insert-image-from-clipboard "images" "image/png" "png"))

(use-package pdf-tools :ensure t :defer t
  :config (progn
            (evil-make-overriding-map pdf-view-mode-map 'normal)
            (evil-define-key 'normal pdf-view-mode-map
              "gg" 'pdf-view-first-page
              "G" 'pdf-view-last-page
              "h" 'pdf-view-previous-page-command
              "j" (lambda () (interactive) (pdf-view-next-line-or-next-page 5))
              "k" (lambda () (interactive) (pdf-view-previous-line-or-previous-page 5))
              "l" 'pdf-view-next-page-command
              (kbd "C-o") 'pdf-history-backward
              (kbd "C-i") 'pdf-history-forward
              "m" 'pdf-view-position-to-register
              "'" 'pdf-view-jump-to-register
              "/" 'pdf-occur
              "o" 'pdf-outline
              "f" 'pdf-links-action-perform
              "b" 'pdf-view-midnight-minor-mode)))

;; (pdf-tools-install)

(defun dump-url-at-point ()
  (interactive)
  (save-excursion
    (let ((url (read-string "url: " (thing-at-point 'url))))
      (unless (string-match-p "\\`https?://" url)
        (user-error "Expected an HTTP or HTTPS URL"))
      (end-of-line)
      (newline)
      (call-process "w3m" nil t nil "-dump" url))))

(use-package ansible-doc :ensure t)

(use-package hackernews :ensure t :defer t)

;; (use-package fcitx :ensure t
;;   :config (progn
;;             (fcitx-aggressive-setup)
;;             (setq fcitx-use-dbus t)))

; (use-package rainbow-mode :ensure t)

(use-package dockerfile-mode :ensure t :defer t)

(add-to-list 'auto-mode-alist '("\\.g4\\'" . antlr-mode))

(use-package protobuf-mode :ensure t :defer t)

(use-package lua-mode :ensure t :defer t)

(defun format-query-at-point ()
  (interactive)
  (save-excursion
    (let* ((url (read-string "url: " (thing-at-point 'sentence)))
           (query (url-parse-query-string url)))
      (end-of-line)
      (open-line 1)
      (next-line 1)
      (insert
       (string-join
        (-map (lambda (x) (concat "|" (car x) "|" (cadr x) "|")) query) "\n")))))

(use-package switch-window :ensure t
  :config (progn
            (setq switch-window-shortcut-style 'qwerty)))

(use-package plantuml-mode :ensure t
  :config (progn
            (setq plantuml-jar-path (expand-file-name "~/.plantuml.jar"))))

(use-package purescript-mode :ensure t)

(use-package psc-ide :ensure t
  :defer t
  :init
  (add-hook 'purescript-mode-hook
            (lambda ()
              (psc-ide-mode)
              (flycheck-mode)
              (turn-on-purescript-indentation))))

(use-package string-inflection :ensure t)

(use-package graphql-mode :ensure t :defer t)

(use-package focus :ensure t)

(use-package racket-mode :ensure t :defer t)

(use-package feature-mode :ensure t :defer t)

(use-package dart-mode :ensure t :defer t)

(use-package org-roam
  :ensure t
  :commands (org-roam-buffer-toggle org-roam-node-find org-roam-node-insert org-roam-graph)
  :custom (org-roam-directory "~/notes/org")
  :bind (:map org-mode-map
              ("C-r C-r" . org-roam-buffer-toggle)
              ("C-r C-f" . org-roam-node-find)
              ("C-r C-g" . org-roam-graph)
              ("C-r C-i" . org-roam-node-insert)
              ("C-r C-I" . zf/org-roam-insert-immediate)))

(defvar org-roam-capture-templates)
(defun zf/org-roam-insert-immediate ()
  (interactive)
  (require 'org-roam)
  (let ((org-roam-capture-templates
         (list (append (car org-roam-capture-templates) '(:immediate-finish t)))))
    (call-interactively #'org-roam-node-insert)))

(put 'narrow-to-region 'disabled nil)

(use-package deft
  :ensure t
  :config (setq deft-extension "org"
                deft-directory org-directory
                deft-text-mode 'org-mode
                deft-use-filename-as-title t))
(evil-set-initial-state 'deft-mode 'emacs)

(setq server-name "server")

;; (require 'peg-mode)

(defun zf/rustc-current-file ()
  "rustc"
  (interactive)
  (let ((compilation-save-buffers-predicate 'ignore)
        (compilation-ask-about-save nil))
    (compile (concat "rustc -o tmp --edition 2021 " (buffer-file-name) " && ./tmp") t)))

(defun zf/rustc-expand-current-file ()
  "rustc"
  (interactive)
  (let ((compilation-save-buffers-predicate 'ignore)
        (compilation-ask-about-save nil))
    (compile (concat "rustc -Zunpretty=expanded " (buffer-file-name)) t)))

;; (use-package beacon
;;   :ensure t)

;; (beacon-mode 1)

(use-package envrc
  :ensure t
  :config (envrc-global-mode))

(use-package treemacs
  :ensure t
  :defer t
  :config
  (setq treemacs-width 60)
  (setq treemacs-display-icons-p nil)
  (setq treemacs-header-icons-p nil)
  )

;; :bind (:map treemacs-mode-map (("j" . treemacs-next-line) ("k" . treemacs-previous-line)))

(use-package treemacs-evil
  :ensure t :after treemacs)

(use-package valign :ensure t)

(provide 'zf-packages)
