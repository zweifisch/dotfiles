;;; zf-terminal.el --- Personal terminal configuration -*- lexical-binding: t; -*-

(defun zf/visible-vterms ()
  "Return live vterm buffers displayed elsewhere on the selected frame."
  (seq-filter
   (lambda (buffer)
     (and (not (eq buffer (current-buffer)))
          (with-current-buffer buffer
            (and (derived-mode-p 'vterm-mode)
                 vterm--term (process-live-p vterm--process)))))
   (delete-dups (mapcar #'window-buffer (window-list nil 'no-minibuf)))))

(defun zf/vterm-send-selection ()
  "Send the Evil visual selection as plain input to a visible vterm and submit it."
  (interactive)
  (unless (evil-visual-state-p) (user-error "Select text in Evil visual mode"))
  (pcase-let* ((`(,beg ,end ,type . ,_) (evil-visual-range))
               (text (if (eq type 'block)
                         (mapconcat #'substring-no-properties
                                    (extract-rectangle beg end) "\n")
                       (buffer-substring-no-properties beg end)))
               (targets (zf/visible-vterms))
               (target (pcase targets
                         ('nil (user-error "Show a running vterm in another window"))
                         (`(,only) only)
                         (_ (get-buffer (completing-read
                                         "Send to vterm: "
                                         (mapcar #'buffer-name targets) nil t))))))
    (unless (memq target (zf/visible-vterms))
      (user-error "That vterm is no longer visible or running"))
    ;; Visual-line selections include the final newline. Submit only once.
    (with-current-buffer target
      ;; A remote shell may treat bracketed-paste markers as command text.
      (vterm-send-string (string-remove-suffix "\n" text))
      (vterm-send-return))
    (evil-exit-visual-state)))

;; brew install cmake libtool libvterm
(defun zf/vterm-send-control-a ()
  "Send one literal Control-A to the terminal."
  (interactive)
  (vterm-send-key "a" nil nil t))

(defun zf/vterm-prefix (mode &rest _)
  "Restore personal bindings after evil-collection configures vterm."
  (when (eq mode 'vterm)
    ;; Vterm binds both the terminal and graphical Return events locally.
    (evil-define-key* 'visual vterm-mode-map
      (kbd "RET") #'zf/vterm-send-selection
      (kbd "<return>") #'zf/vterm-send-selection)
    (let ((map (make-sparse-keymap)))
      (set-keymap-parent map (lookup-key global-map (kbd "C-a")))
      (define-key map (kbd "C-a") #'zf/vterm-send-control-a)
      (define-key vterm-mode-map (kbd "C-a") map)
      (evil-define-key* '(normal insert) vterm-mode-map (kbd "C-a") map))))

(add-hook 'evil-collection-setup-hook #'zf/vterm-prefix)

(use-package vterm
    :ensure t
    :config
    (zf/vterm-prefix 'vterm)
    (evil-define-key 'insert vterm-mode-map
      (kbd "C-u") #'vterm--self-insert
      (kbd "C-r") #'vterm--self-insert
      (kbd "C-d") #'vterm--self-insert
      (kbd "C-z") #'vterm--self-insert))

(setq vterm-enable-manipulate-selection-data-by-osc52 t)

(when (display-graphic-p)
  (dolist (range '((#x2722 . #x273D)   ; ✢ ✳ ✶ ✻ ✽ spinner
                   (#x23BF . #x23BF)   ; ⎿
                   (#x23FA . #x23FA))) ; ⏺
    (set-fontset-font t range "Menlo")))

(add-to-list 'face-font-rescale-alist '("Arial Unicode MS" . 0.85))

(require 'shpool)

(provide 'zf-terminal)
