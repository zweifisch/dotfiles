
(use-package helm-themes :ensure t)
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

(load-theme 'spacemacs-dark t)

(setq projectile-mode-line '(:eval (format " [%s]" (projectile-project-name))))


(when (display-graphic-p)
  (set-face-attribute 'default nil :font "Fira Code-12" :weight 'normal)
  (dolist (charset '(kana han symbol cjk-misc bopomofo))
    (set-fontset-font t charset (font-spec :family "WenQuanYi Micro Hei Mono"
                                           :size 11))))

(provide 'theme-conf)
