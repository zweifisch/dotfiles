;;; .emacs --- Startup -*- lexical-binding: t; -*-

(let ((root (file-name-directory (file-truename (or load-file-name user-init-file)))))
  (add-to-list 'load-path (expand-file-name ".el" root)))
(setq load-prefer-newer t)
(require 'zf-core)
;; Let evil-collection provide mode bindings when Evil loads.
(setq evil-want-keybinding nil)
(require 'package)
(setq package-archives
      '(("melpa" . "https://melpa.org/packages/")
        ("gnu"   . "https://elpa.gnu.org/packages/")))

(unless (bound-and-true-p package--initialized)
  (package-initialize))

(require 'use-package)
(use-package elm-mode :ensure t :defer t)
(use-package know-your-http-well :ensure t :defer t)
(use-package bison-mode :ensure t :defer t)

(let ((gc-cons-threshold (* 64 1024 1024)))
  (require 'zf-project)
  (require 'zf-evil)
  (require 'zf-completion)
  (require 'zf-packages)
  (require 'zf-programming)
  (require 'zf-terminal)
  (require 'zf-ai)
  (require 'zf-commands)
  (require 'zf-git)
  (require 'local-conf nil 'noerror))
