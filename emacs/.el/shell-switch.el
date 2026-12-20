;;; shell-switch.el  -*- lexical-binding: t; -*-

(defun shell-switch-eshell-here ()
  "Opens up a new shell in the directory associated with the
current buffer's file. The eshell is renamed to match that
directory to make multiple eshell windows easier."
  (interactive)
  (let* ((parent (if (buffer-file-name)
                     (file-name-directory (buffer-file-name))
                   default-directory))
         (height (/ (window-total-height) 3))
         (name   (car (last (split-string parent "/" t)))))
    (split-window-vertically (- height))
    (other-window 1)
    (eshell "new")
    (rename-buffer (concat "*eshell: " name "*"))))

(defun shell-switch-vterm-here ()
  "Opens up a new shell in the directory associated with the
current buffer's file. The shell is renamed to match that
directory to make multiple shell windows easier."
  (interactive)
  (let* ((parent (if (buffer-file-name)
                     (file-name-directory (buffer-file-name))
                   default-directory))
         (height (/ (window-total-height) 3))
         (name   (car (last (split-string parent "/" t)))))
    (split-window-vertically (- height))
    (other-window 1)
    (vterm)
    (rename-buffer (concat "*vterm: " name "*"))))

(defun shell-switch-is-shell (buffer)
  (or
   (eq 'vterm-mode
       (with-current-buffer buffer major-mode))
   (eq 'term-mode
       (with-current-buffer buffer major-mode))
   (eq 'eshell-mode
       (with-current-buffer buffer major-mode))))

(defun shell-buffer-names (&optional buffers)
  (mapcar #'buffer-name (seq-filter #'shell-switch-is-shell (or buffers (buffer-list)))))

(defun switch-to-shell-in-project ()
  (interactive)
  (let* ((project (project-current t))
         (default-directory (project-root project))
         (buffers (seq-filter #'shell-switch-is-shell (project-buffers project))))
    (pcase buffers
      ('nil (shell-switch-vterm-here))
      (`(,only) (switch-to-buffer only))
      (_ (switch-to-buffer (completing-read "Shell: " (mapcar #'buffer-name buffers) nil t))))))

(defun switch-to-shell ()
  (interactive)
  (switch-to-buffer (completing-read "Shell: " (shell-buffer-names) nil t)))

(provide 'shell-switch)
