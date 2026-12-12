;;; shpool.el --- Manage shpool shell sessions from Emacs -*- lexical-binding: t -*-

;; Author: ZHOU Feng <zf.pascal@gmail.com>
;; Version: 0.1.0
;; Package-Requires: ((emacs "29.1"))
;; Keywords: terminals, processes

;; This file is not part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Persistent shells that survive Emacs crashes and restarts.
;;
;; Each shell runs in a shpool (https://github.com/shell-pool/shpool)
;; session owned by the shpool daemon, not by Emacs.  Emacs only hosts
;; a terminal buffer (vterm or eat) attached to it, so window layout and
;; buffer switching stay in Emacs, with no tmux/zellij in between.
;;
;; Commands:
;;   `shpool'               switch to, attach, or create a session
;;   `shpool-list'          tabulated list of sessions, with filtering
;;   `shpool-kill'          end a session and close its buffer
;;   `shpool-reattach-all'  recreate buffers for every live session
;;                          (e.g. after Emacs crashed)
;;
;; In the `shpool-list' buffer:
;;   RET attach   / filter   k kill   c new   g refresh   q quit
;;
;; Suggested bindings:
;;   (keymap-global-set "C-c s" #'shpool)
;;   (keymap-global-set "C-c S" #'shpool-list)
;;
;; Requires either the vterm or the eat package, see
;; `shpool-terminal-backend'.

;;; Code:

(require 'cl-lib)
(require 'tabulated-list)

(defvar vterm-shell)
(defvar eat-buffer-name)
(declare-function vterm "ext:vterm" (&optional arg))
(declare-function eat "ext:eat" (&optional program arg))

;;;; Customization

(defgroup shpool nil
  "Manage shpool shell sessions."
  :group 'terminals
  :prefix "shpool-")

(defcustom shpool-program "shpool"
  "Name or path of the shpool executable."
  :type 'string)

(defcustom shpool-terminal-backend 'vterm
  "Terminal emulator used to attach to sessions."
  :type '(choice (const :tag "vterm" vterm)
                 (const :tag "eat" eat)))

(defcustom shpool-attach-force t
  "Non-nil means attach with --force.
This takes over a session still held by a dead client, such as an
Emacs that crashed."
  :type 'boolean)

(defcustom shpool-buffer-name-format "*sh:%s*"
  "Format string for session buffer names; %s is the session name."
  :type 'string)

;;;; Core

(defun shpool--buffer-name (name)
  "Return the buffer name for session NAME."
  (format shpool-buffer-name-format name))

(defun shpool--parse ()
  "Return live sessions as a list of (NAME STARTED STATUS)."
  (ignore-errors
    (mapcar (lambda (line)
              (let ((cols (split-string line "\t" t "[ ]+")))
                (if (>= (length cols) 3)
                    (list (nth 0 cols) (nth 1 cols) (nth 2 cols))
                  ;; Fallback if the columns are not tab-separated.
                  (let ((words (split-string line)))
                    (list (car words) "" (car (last words)))))))
            ;; cdr skips the header row.
            (cdr (process-lines shpool-program "list")))))

(defun shpool--read-name (prompt &optional require-match)
  "Read a session name with PROMPT, annotating each with its status.
REQUIRE-MATCH is passed to `completing-read'."
  (let* ((sessions (shpool--parse))
         (annotate (lambda (name)
                     (when-let ((row (assoc name sessions)))
                       (concat "  " (propertize (nth 2 row) 'face 'shadow))))))
    (completing-read
     prompt
     (lambda (input pred action)
       (if (eq action 'metadata)
           `(metadata (annotation-function . ,annotate))
         (complete-with-action action (mapcar #'car sessions) input pred)))
     nil require-match)))

(defun shpool--attach-command (name)
  "Return the shell command that attaches to session NAME."
  (mapconcat #'shell-quote-argument
             (append (list shpool-program "attach")
                     (and shpool-attach-force '("-f"))
                     (list name))
             " "))

(defun shpool--open-terminal (bufname command)
  "Run COMMAND in a new terminal buffer named BUFNAME."
  (pcase shpool-terminal-backend
    ('vterm
     (require 'vterm)
     (let ((vterm-shell command))
       (vterm bufname)))
    ('eat
     (require 'eat)
     (let ((eat-buffer-name bufname))
       (eat command t)))
    (other (user-error "Unknown `shpool-terminal-backend': %S" other))))

;;;###autoload
(defun shpool (name)
  "Switch to shpool session NAME, attaching or creating it as needed."
  (interactive (list (shpool--read-name "Shell: ")))
  (let ((bufname (shpool--buffer-name name)))
    (if (get-buffer bufname)
        (pop-to-buffer bufname)
      (shpool--open-terminal bufname (shpool--attach-command name)))))

;;;###autoload
(defun shpool-kill (name)
  "End shpool session NAME and close its buffer."
  (interactive (list (shpool--read-name "Kill shell: " t)))
  (call-process shpool-program nil nil nil "kill" name)
  (when-let ((buf (get-buffer (shpool--buffer-name name))))
    (let ((kill-buffer-query-functions nil))
      (kill-buffer buf))))

;;;###autoload
(defun shpool-reattach-all ()
  "Create a buffer for every live session that does not have one."
  (interactive)
  (dolist (row (shpool--parse))
    (save-window-excursion (shpool (car row)))))

;;;; Session list buffer

(defvar-local shpool-list-filter nil
  "Regexp limiting which sessions `shpool-list' shows, or nil for all.")

(defvar-keymap shpool-list-mode-map
  :parent tabulated-list-mode-map
  "RET" #'shpool-list-attach
  "/"   #'shpool-list-set-filter
  "k"   #'shpool-list-kill
  "c"   #'shpool)

(define-derived-mode shpool-list-mode tabulated-list-mode "shpool"
  "Major mode listing live shpool sessions.
\\{shpool-list-mode-map}"
  (setq tabulated-list-format
        [("Name" 24 t) ("Status" 14 t) ("Started" 28 t) ("Buffer" 0 nil)])
  (setq tabulated-list-sort-key '("Name"))
  (add-hook 'tabulated-list-revert-hook #'shpool-list--refresh nil t)
  (tabulated-list-init-header))

(defun shpool-list--refresh ()
  "Reload `tabulated-list-entries', applying `shpool-list-filter'."
  (setq tabulated-list-entries
        (cl-loop for (name started status) in (shpool--parse)
                 for buf = (get-buffer (shpool--buffer-name name))
                 when (or (null shpool-list-filter)
                          (string-match-p shpool-list-filter
                                          (concat name " " status)))
                 collect (list name (vector name status started
                                            (if buf (buffer-name buf) ""))))))

;;;###autoload
(defun shpool-list ()
  "List shpool sessions.
RET attach, / filter, k kill, c new, g refresh, q quit."
  (interactive)
  (let ((buf (get-buffer-create "*shpool*")))
    (with-current-buffer buf
      (unless (derived-mode-p 'shpool-list-mode)
        (shpool-list-mode))
      (revert-buffer))
    (pop-to-buffer-same-window buf)))

(defun shpool-list-attach ()
  "Attach to the session on the current line."
  (interactive)
  (shpool (or (tabulated-list-get-id) (user-error "No session on this line"))))

(defun shpool-list-kill ()
  "Kill the session on the current line, after confirming."
  (interactive)
  (let ((name (or (tabulated-list-get-id) (user-error "No session on this line"))))
    (when (y-or-n-p (format "Kill shell %s and everything running in it? " name))
      (shpool-kill name)
      (revert-buffer))))

(defun shpool-list-set-filter (regexp)
  "Show only sessions whose name or status matches REGEXP.
Empty input clears the filter."
  (interactive (list (read-string "Filter regexp (empty = all): ")))
  (setq shpool-list-filter (unless (string-empty-p regexp) regexp))
  (setq mode-name (if shpool-list-filter
                      (format "shpool[%s]" shpool-list-filter)
                    "shpool"))
  (revert-buffer))

(provide 'shpool)
;;; shpool.el ends here
