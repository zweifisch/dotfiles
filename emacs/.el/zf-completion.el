;;; zf-completion.el --- Personal completion configuration -*- lexical-binding: t; -*-

(use-package vertico :ensure t :init (vertico-mode 1))
(use-package marginalia :ensure t :init (marginalia-mode 1))
(use-package orderless
  :ensure t
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles partial-completion)))))
(use-package consult
  :ensure t
  :bind (("C-s" . consult-line)
         ("C-x b" . consult-buffer)
         ("M-g g" . consult-goto-line)
         ("M-s r" . consult-ripgrep)))
(use-package embark :ensure t :bind ("C-." . embark-act))
(savehist-mode 1)

;; Shpool uses Helm's marked candidates for bulk operations.
(use-package helm :ensure t :defer t
  :config (define-key helm-map (kbd "ESC") #'helm-keyboard-quit))


(use-package corfu
  :ensure t
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.15)
  (corfu-auto-prefix 2)
  (corfu-cycle t)
  :init (global-corfu-mode 1))
(use-package cape
  :ensure t
  :commands (cape-file cape-dabbrev)
  :init
  (add-hook 'completion-at-point-functions #'cape-file 90)
  (add-hook 'completion-at-point-functions #'cape-dabbrev 95))

(provide 'zf-completion)
