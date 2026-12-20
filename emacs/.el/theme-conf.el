;;; theme-conf.el  -*- lexical-binding: t; -*-


;; (use-package zenburn-theme :ensure t)
;; (use-package color-theme-sanityinc-tomorrow :ensure t)

;; (use-package moe-theme :ensure t)
;; (use-package material-theme :ensure t)
;; (use-package leuven-theme :ensure t)
;; (use-package twilight-bright-theme :ensure t)
;; (use-package monokai-theme :ensure t)
;; (use-package darkokai-theme :ensure t)
;; (use-package tao-theme :ensure t)
;; (use-package gruvbox-theme :ensure t)
;; (use-package doom-themes :ensure t)
(use-package subatomic-theme :ensure t)

(use-package spacemacs-theme :ensure t)

(use-package kaolin-themes
  :ensure t
  :config
  ;; (load-theme 'kaolin-dark t)
  ;; (kaolin-treemacs-theme)
  )

(load-theme 'spacemacs-dark t t)
;; Org inherits outline faces. Older Spacemacs themes also inherit in
;; the opposite direction, which Emacs 31 rejects on graphical frames.
(let ((settings (get 'spacemacs-dark 'theme-settings)))
  (dotimes (index 8)
    (let* ((level (1+ index))
           (outline (intern (format "outline-%d" level)))
           (org (intern (format "org-level-%d" level)))
           (target (seq-find (lambda (entry) (eq (nth 1 entry) outline)) settings))
           (spec (seq-find (lambda (entry) (eq (nth 1 entry) org)) settings)))
      (when (and spec (eq (plist-get (cadar (nth 3 target)) :inherit) org))
        (setf (nth 3 target) (nth 3 spec))))))
(enable-theme 'spacemacs-dark)

(when (display-graphic-p)
  (set-face-attribute 'default nil :font "Fira Code-12" :weight 'normal)
  (dolist (charset '(kana han symbol cjk-misc bopomofo))
    (set-fontset-font t charset (font-spec :family "WenQuanYi Micro Hei Mono"
                                           :size 11))))

(provide 'theme-conf)
