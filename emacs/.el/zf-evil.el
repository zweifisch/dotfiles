;;; zf-evil.el --- Personal evil configuration -*- lexical-binding: t; -*-

; evil

(setq evil-undo-system 'undo-redo)
(use-package evil :ensure t)
(use-package evil-indent-textobject :ensure t)
(use-package evil-matchit :ensure t)
(use-package evil-leader :ensure t)
(use-package evil-god-state :ensure t)

(use-package evil-collection :ensure t)
(evil-collection-init 'vterm)

(evil-leader/set-leader "|")
(global-evil-leader-mode 1)
(evil-mode 1)

(setq-default evil-symbol-word-search t)

(evil-set-initial-state 'ibuffer-mode 'normal)
(evil-define-key 'normal ibuffer-mode
  "j" 'ibuffer-forward-line
  "k" 'ibuffer-backward-line)

;; Don't wait for any other keys after escape is pressed.
(setq evil-esc-delay 0)

(define-key evil-normal-state-map " " 'evil-toggle-fold)
(define-key evil-normal-state-map ";" 'evil-ex)
(define-key evil-normal-state-map (kbd "<up>") 'evil-scroll-line-up)
(define-key evil-normal-state-map (kbd "<down>") 'evil-scroll-line-down)

(define-key evil-visual-state-map (kbd "RET") #'zf/vterm-send-selection)

;; Allow spaces in Orderless queries.
(define-key minibuffer-local-completion-map (kbd "SPC") #'self-insert-command)

(defun zf/minibuffer-keyboard-quit ()
  "Abort recursive edit.
In Delete Selection mode, if the mark is active, just deactivate it;
then it takes a second \\[keyboard-quit] to abort the minibuffer."
  (interactive)
  (if (and delete-selection-mode transient-mark-mode mark-active)
      (setq deactivate-mark t)
    (when (get-buffer "*Completions*") (delete-windows-on "*Completions*"))
    (abort-recursive-edit)))

(define-key evil-normal-state-map [escape] 'keyboard-quit)
(define-key evil-visual-state-map [escape] 'keyboard-quit)
(define-key minibuffer-local-map [escape] 'zf/minibuffer-keyboard-quit)
(define-key minibuffer-local-ns-map [escape] 'zf/minibuffer-keyboard-quit)
(define-key minibuffer-local-completion-map [escape] 'zf/minibuffer-keyboard-quit)
(define-key minibuffer-local-must-match-map [escape] 'zf/minibuffer-keyboard-quit)
(define-key minibuffer-local-isearch-map [escape] 'zf/minibuffer-keyboard-quit)
(global-set-key [escape] 'evil-exit-emacs-state)

(defun zf/open-in-tmux ()
  "open current path in tmux"
  (interactive)
  (call-process "tmux" nil nil nil "new-window" "-c" default-directory))

(defun zf/open-project-in-tmux ()
  "open current project in tmux"
  (interactive)
  (call-process "tmux" nil nil nil "new-window" "-c"
                (or (vc-root-dir) (user-error "No project root"))))

; evil-leader
(evil-leader/set-key

  "f" 'project-find-file
  "F" 'find-file
  "z" 'consult-imenu

  "B" 'consult-buffer

  "b" 'consult-project-buffer
  "R" 'consult-recent-file
  "r" 'zf/project-recent-file
  "j" 'consult-bookmark

  "A" 'org-agenda
  "h" 'consult-org-heading

  "t" 'org-narrow-to-subtree
  ;; "T" 'widen

  "T" 'treemacs

  "i" 'consult-imenu

  "g" 'zf/project-search

  "G" 'consult-ripgrep
  "o" 'zf/open-in-tmux
  "O" 'zf/open-project-in-tmux
  "e" 'shpool-helm-project
  "E" 'shpool-helm
  ;; "e" 'eshell-here
  ;; "e" 'switch-to-shell-in-project

  ;; "e" 'multi-vterm-project
  ;; "E" 'multi-vterm-dedicated-toggle

  ;; "i" 'ein:notebooklist-open
  "c" 'org-capture
  "s" 'magit-status
  "a" 'avy-goto-word-or-subword-1
  ;; "v" 'wg-switch-to-workgroup
  ;; "V" 'zf/project-perspective
  "v" 'persp-switch
  "V" 'project-switch-project
  ;; "m" 'mu4e
  "d" 'dictionary-search
  "D"  'youdao-dictionary-search-at-point
  ;; "D" 'bing-dict-at-point
  )

(evil-define-key 'normal global-map
  "gj" 'avy-goto-word-or-subword-1
  "," 'evil-execute-in-god-state)

(global-set-key (kbd "C-a") nil)
(global-set-key (kbd "C-a |") 'evil-window-vsplit)
(global-set-key (kbd "C-a -") 'evil-window-split)
(global-set-key (kbd "C-a p") 'persp-prev)
(global-set-key (kbd "C-a n") 'persp-next)
(global-set-key (kbd "C-a a") 'shpool-next-attention)
(global-set-key (kbd "C-a q") 'shpool-dismiss-popup)
(global-set-key (kbd "C-a e") 'shpool-helm-project-popup)
(global-set-key (kbd "C-a E") 'shpool-helm-popup)
(global-set-key (kbd "C-a t") 'shpool-toggle-popup)
(global-set-key (kbd "C-a s") 'shpool-scratch)
(global-set-key (kbd "C-a S") 'shpool-scratch-new)
(global-set-key (kbd "C-a c") 'zf/project-perspective)
(global-set-key (kbd "C-a ,") 'persp-rename)
(global-set-key (kbd "C-a x") 'persp-kill)
(global-set-key (kbd "C-a l") 'evil-window-right)
(global-set-key (kbd "C-a h") 'evil-window-left)
(global-set-key (kbd "C-a j") 'evil-window-down)
(global-set-key (kbd "C-a k") 'evil-window-up)
(global-set-key (kbd "C-a H") 'winner-undo)
(global-set-key (kbd "C-a L") 'winner-redo)
(global-set-key (kbd "C-a =") 'balance-windows)
(global-set-key (kbd "C-a f") 'switch-window)

; recentf
(recentf-mode 1)
(setq recentf-max-saved-items 512)

; evil-nerd-commenter
(eval-after-load 'evil-nerd-commenter-operator
  '(progn
     (define-key evil-normal-state-map "gc" 'evilnc-comment-operator)
     (define-key evil-visual-state-map "gc" 'evilnc-comment-operator)))

(use-package evil-nerd-commenter :ensure t)


(use-package evil-surround :ensure t
  :config (global-evil-surround-mode 1))

(provide 'zf-evil)
