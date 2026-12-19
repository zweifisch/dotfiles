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
;; a vterm buffer attached to it, so window layout and
;; buffer switching stay in Emacs, with no tmux/zellij in between.
;;
;; Commands:
;;   `shpool'               switch to, attach, or create a session
;;   `shpool-project'       same, scoped to the current project
;;   `shpool-list'          tabulated list of sessions, with filtering
;;   `shpool-kill'          end a session and close its buffer
;;   `shpool-reattach-all'  recreate buffers for every live session
;;                          (e.g. after Emacs crashed)
;;   `shpool-helm'          helm picker: attach, kill (marked), or create
;;   `shpool-helm-project'  same picker scoped to the current project
;;   `shpool-next-attention' visit the first unseen completion across projects
;;   `shpool-dismiss-popup' close the temporary view without ending the shell
;;   `shpool-scratch'       toggle a reusable project shell in a popup
;;   `shpool-scratch-new'   open a fresh numbered shell without a recipe
;;   `shpool-move-to-project' assign the current or selected shell to a project
;;   `shpool-remove-from-project' make the shell global
;;
;; Assignments change picker labels only.  The daemon session name, vterm
;; buffer name and working directory stay unchanged.  Requires shpool list
;; --json with started_at_unix_ms to distinguish reused session names.
;;   `shpool-temp'          new throwaway session that types a recipe
;;                          from `shpool-temp-file' ("name: command"
;;                          lines; `shpool-temp-edit-recipes' opens it)
;;
;; Agent marks: an agent hook prints an escape sequence to its terminal,
;; wherever the agent runs (e.g. in a docker container), and vterm hands
;; it to `shpool-agent-report'.  The hook command is just:
;;
;;   printf '\033]51;Eshpool-agent done\007' >/dev/tty
;;
;; (use "running" when a prompt is submitted).  Claude Code runs hooks
;; without a controlling terminal, so there /dev/tty fails; write to
;; /proc/PID/fd/1 of the nearest parent whose stdout is a pty instead.
;; `shpool-list' and `shpool-helm' show the mark; "done" clears once
;; you look at the buffer.
;;
;; In the `shpool-list' buffer:
;;   RET attach   / filter   k kill   c new   g refresh   q quit
;;
;; Suggested bindings:
;;   (keymap-global-set "C-c s" #'shpool)
;;   (keymap-global-set "C-c S" #'shpool-list)
;;
;; Requires the vterm package.

;;; Code:

(require 'cl-lib)
(require 'project)
(require 'tabulated-list)

(defvar vterm-shell)
(defvar vterm-buffer-name-string)
(declare-function vterm "ext:vterm" (&optional arg))

;;;; Customization

(defgroup shpool nil
  "Manage shpool shell sessions."
  :group 'terminals
  :prefix "shpool-")

(defcustom shpool-program "shpool"
  "Name or path of the shpool executable."
  :type 'string)

(defcustom shpool-attach-force t
  "Non-nil means attach with --force.
This takes over a session still held by a dead client, such as an
Emacs that crashed."
  :type 'boolean)

(defcustom shpool-display-buffer-action
  '((display-buffer-reuse-window display-buffer-same-window))
  "How `shpool', `shpool-list', `shpool-helm' and `shpool-temp' show a session.
A `display-buffer' action.  The default jumps to a window already
showing the session, else uses the selected window.  For example,
\\='((display-buffer-reuse-window display-buffer-use-some-window))
uses another window instead.  Entries in `display-buffer-alist'
matching the buffer name take precedence."
  :type 'sexp)

(defcustom shpool-buffer-name-format "*sh:%s*"
  "Format string for session buffer names; %s is the session name."
  :type 'string)


;;;; Core

(defun shpool--buffer-name (name)
  "Return the buffer name for session NAME."
  (format shpool-buffer-name-format name))

(defcustom shpool-assignments-file
  (locate-user-emacs-file "shpool-projects.el")
  "File storing project overrides keyed by session name and start time."
  :type 'file)

(defun shpool--assignments ()
  "Read project assignments as data."
  (when (file-exists-p shpool-assignments-file)
    (with-temp-buffer
      (insert-file-contents shpool-assignments-file)
      (read (current-buffer)))))

(defun shpool--parse ()
  "Return live rows (NAME STARTED STATUS DISPLAY START-MS)."
  (let* ((data (json-parse-string
                (mapconcat #'identity (process-lines shpool-program "list" "--json") "\n")
                :object-type 'alist :array-type 'list))
         (assignments (shpool--assignments)))
    (cl-loop for session in (alist-get 'sessions data)
             for name = (alist-get 'name session)
             for ms = (alist-get 'started_at_unix_ms session)
             for display = (cdr (assoc (list name ms) assignments))
             collect (list name (format-time-string "%F %T" (/ ms 1000.0))
                           (format "%s" (alist-get 'status session))
                           (or display name) ms))))

(defun shpool--label (row &optional prefix)
  "Return ROW's display name without optional project PREFIX."
  (substring (or (nth 3 row) (car row)) (length prefix)))

(defun shpool--resolve-name (name rows)
  "Resolve displayed NAME to the daemon identity, or a free new name."
  (or (car (cl-find name rows :key #'shpool--label :test #'equal))
      (and (assoc name rows)
           (user-error "Session %s was moved to %s. Choose another name"
                       name (shpool--label (assoc name rows))))
      name))

(defun shpool--sessions-by-use (&optional prefix)
  "Return live rows from `shpool--parse' grouped as (CONNECTED . OTHERS).
CONNECTED sessions have a buffer in this Emacs, most recently used
first; OTHERS keep the order of shpool list.
When PREFIX is set, include only names starting with it."
  (let* ((buffers (buffer-list))
         (rank (lambda (row)
                 (cl-position (get-buffer (shpool--buffer-name (car row)))
                              buffers))))
    (cl-loop for row in (shpool--parse)
             when (or (null prefix) (string-prefix-p prefix (shpool--label row)))
             if (funcall rank row) collect row into connected
             else collect row into others
             finally return
             (cons (sort connected
                         (lambda (a b) (< (funcall rank a) (funcall rank b))))
                   others))))

(defun shpool--read-name (prompt &optional require-match prefix)
  "Read a session name with PROMPT, annotating each with its status.
Sessions are grouped into connected (most recently used first) and
not connected.  REQUIRE-MATCH is passed to `completing-read'.
With PREFIX, offer only matching sessions and prompt for the suffix."
  (let* ((groups (shpool--sessions-by-use prefix))
         (sessions (append (car groups) (cdr groups)))
         (labels (lambda (row) (shpool--label row prefix)))
         (names (mapcar labels sessions))
         (annotate (lambda (name)
                     (when-let ((row (cl-find name sessions :key labels :test #'equal)))
                       (concat "  " (propertize (nth 2 row) 'face 'shadow)))))
         (group (lambda (name transform)
                  (cond (transform name)
                        ((cl-find name (car groups) :key labels :test #'equal) "Connected")
                        (t "Not connected"))))
         (choice
          (completing-read
           prompt
           (lambda (input pred action)
             (if (eq action 'metadata)
                 `(metadata (annotation-function . ,annotate)
                            (group-function . ,group)
                            (display-sort-function . identity)
                            (cycle-sort-function . identity))
               (complete-with-action action names input pred)))
           nil require-match)))
    (when (equal choice "") (user-error "Enter a session name"))
    (shpool--resolve-name (concat prefix choice)
                          (if prefix (shpool--parse) sessions))))

(defcustom shpool-project-aliases nil
  "Alist of project root directories and unique short session prefixes.
For example, ((\"~/src/api\" . \"work-api\")).  Omit the trailing colon."
  :type '(alist :key-type directory :value-type string))

(defun shpool--project-root ()
  "Return the local project root, or nil outside a local project."
  (unless (file-remote-p default-directory)
    (or (and (fboundp 'projectile-project-root) (projectile-project-root))
        (when-let ((project (project-current))) (project-root project)))))

(defun shpool--project-prefix (&optional directory)
  "Return the prefix for DIRECTORY or the current project, including colon."
  (when-let ((root (or directory (shpool--project-root))))
    (let* ((dir (directory-file-name (expand-file-name root)))
           (alias (cl-loop for (path . id) in shpool-project-aliases
                           when (equal dir (directory-file-name (expand-file-name path)))
                           return id))
           (id (or alias (file-name-nondirectory dir))))
      (concat (replace-regexp-in-string "[^[:alnum:]_.-]+" "-" id) ":"))))

(defun shpool--attach-command (name)
  "Attach to NAME, starting new shells in the local project root."
  (let ((dir (unless (file-remote-p default-directory)
               (or (shpool--project-root) default-directory))))
    (mapconcat #'shell-quote-argument
               (append (list shpool-program "attach")
                       (and shpool-attach-force '("-f"))
                       (and dir (list "--dir" (expand-file-name dir)))
                       (list name))
               " ")))

(defvar-local shpool--session-name nil
  "Daemon session attached to this vterm buffer.")

(defvar-local shpool--title nil
  "Last terminal title reported by an attached shpool shell.")

(defun shpool--record-title (title)
  "Save TITLE for the session list without renaming the terminal buffer."
  (when (local-variable-p 'shpool--title)
    (setq shpool--title
          (string-trim (replace-regexp-in-string "[[:cntrl:]]+" " " title)))))

;;;; Agent state (reported through the terminal)

;; An agent hook prints an escape sequence to its terminal.  It travels
;; through docker, ssh and shpool to the vterm buffer, so the hook
;; needs nothing on the host.  See the Commentary for the hook command.

(defvar vterm-eval-cmds)
(defvar shpool--list-buffer)

(defvar shpool--agent-states (make-hash-table :test #'equal)
  "Agent state per session name: \"running\" or \"done\".")

(declare-function projectile-relevant-known-projects "ext:projectile" ())

(defun shpool--assign (name prefix)
  "Assign NAME to PREFIX, or make it global for nil."
  (let* ((rows (shpool--parse))
         (row (or (assoc name rows) (user-error "Session is no longer live")))
         (key (list name (nth 4 row)))
         (short (replace-regexp-in-string "\\`[^:]+:" "" (shpool--label row)))
         (display (concat prefix short))
         (entries (shpool--assignments)))
    (when (cl-some (lambda (other)
                     (and (not (eq row other))
                          (member display (list (car other) (shpool--label other)))))
                   rows)
      (user-error "Session name %s is already taken" display))
    (setq entries (cl-remove-if-not
                   (lambda (entry)
                     (let ((live (assoc (caar entry) rows)))
                       (and live (equal (nth 4 live) (cadar entry))
                            (not (equal key (car entry))))))
                   entries))
    (unless (equal name display) (push (cons key display) entries))
    (with-temp-file shpool-assignments-file
      (let ((print-length nil) (print-level nil)) (prin1 entries (current-buffer))))
    (when (buffer-live-p shpool--list-buffer)
      (with-current-buffer shpool--list-buffer (revert-buffer)))
    (message "Session %s now appears as %s" name display)))

;;;###autoload
(defun shpool-move-to-project (name &optional directory)
  "Associate NAME with DIRECTORY without changing the running shell."
  (interactive (list (or shpool--session-name (shpool--read-name "Move shell: " t))))
  (let* ((roots (if (fboundp 'projectile-relevant-known-projects)
                    (projectile-relevant-known-projects)
                  (project-known-project-roots)))
         (root (or directory (completing-read "Move to project: " roots nil t))))
    (when (equal root "") (user-error "Select a project"))
    (shpool--assign name (shpool--project-prefix root))))

;;;###autoload
(defun shpool-remove-from-project (name)
  "Make NAME global without changing the running shell."
  (interactive (list (or shpool--session-name (shpool--read-name "Make global: " t))))
  (shpool--assign name nil))

(defun shpool--agent-state (name)
  "Return the agent state of session NAME (\"running\", \"done\") or nil."
  (gethash name shpool--agent-states))

(defun shpool--agent-label (name)
  "Return a propertized agent state label for session NAME, or \"\"."
  (pcase (shpool--agent-state name)
    ("done" (propertize "done" 'face 'success))
    ("running" (propertize "running" 'face 'shadow))
    ((and (pred stringp) other) other)
    (_ "")))

(defun shpool--set-agent-state (name state)
  "Set session NAME's agent STATE (nil clears it) and refresh the list."
  (if state
      (puthash name state shpool--agent-states)
    (remhash name shpool--agent-states))
  (when (and (buffer-live-p shpool--list-buffer)
             (get-buffer-window shpool--list-buffer t))
    (with-current-buffer shpool--list-buffer
      (revert-buffer))))

(defun shpool-agent-report (state &rest _)
  "Record agent STATE for the session of the current terminal buffer.
Called by vterm (OSC 51;E, see `vterm-eval-cmds') when an agent hook
prints the message to its terminal.  A \"done\" in the selected window is
already seen, so it is not kept."
  (when-let ((name shpool--session-name))
    (shpool--set-agent-state
     name
     (unless (and (equal state "done")
                  (eq (current-buffer) (window-buffer (selected-window))))
       state))))

(defun shpool--clear-seen-done (&rest _)
  "Forget a \"done\" mark once its session buffer is in the selected window."
  (let ((name (buffer-local-value 'shpool--session-name
                                  (window-buffer (selected-window)))))
    (when (and name (equal (shpool--agent-state name) "done"))
      (shpool--set-agent-state name nil))))

(add-hook 'window-selection-change-functions #'shpool--clear-seen-done)
(add-hook 'window-buffer-change-functions #'shpool--clear-seen-done)

(with-eval-after-load 'vterm
  (add-to-list 'vterm-eval-cmds '("shpool-agent" shpool-agent-report)))

;; vterm no longer runs vterm-set-title-functions.
(with-eval-after-load 'vterm
  (advice-add 'vterm--set-title :before #'shpool--record-title))

(defun shpool--allow-detach ()
  "Let Emacs close the local attach process without prompting."
  (when-let ((process (get-buffer-process (current-buffer))))
    (set-process-query-on-exit-flag process nil)))

;; Apply the same policy to existing attachments when reloading shpool.el.
(dolist (buffer (buffer-list))
  (when (buffer-local-value 'shpool--session-name buffer)
    (with-current-buffer buffer (shpool--allow-detach))))

(defun shpool--open-terminal (name command)
  "Run COMMAND in a new vterm buffer for session NAME and return it.
The buffer is not displayed; callers decide where it goes."
  (require 'vterm)
  ;; `vterm' always shows its buffer in the selected window; undo that.
  (save-window-excursion
    (let ((vterm-shell command)
          (vterm-buffer-name-string nil))
      (vterm (shpool--buffer-name name)))
    (setq-local vterm-buffer-name-string nil
                shpool--session-name name
                shpool--title "")
    (shpool--allow-detach)
    (current-buffer)))

(defun shpool--display (buffer)
  "Show session BUFFER using `shpool-display-buffer-action' and select it."
  (pop-to-buffer buffer shpool-display-buffer-action))

;;;###autoload
(defun shpool (name)
  "Switch to session NAME or create it in the current project root.
Outside a local project, use the current local directory.  Where the
buffer appears is set by `shpool-display-buffer-action'."
  (interactive (list (shpool--read-name "Shell: ")))
  (shpool--display
   (or (get-buffer (shpool--buffer-name name))
       (shpool--open-terminal name (shpool--attach-command name)))))

;;;###autoload
(defun shpool-project ()
  "Attach or create by short name in this project, falling back to `shpool'."
  (interactive)
  (if-let ((prefix (shpool--project-prefix)))
      (shpool (shpool--read-name (format "Shell (%s): " prefix) nil prefix))
    (call-interactively #'shpool)))

;;;###autoload
(defun shpool-reset ()
  "Replace the current shpool vterm buffer and reattach to its session.
The shell keeps running, but the old buffer's scrollback is discarded."
  (interactive)
  (unless (and (derived-mode-p 'vterm-mode) shpool--session-name)
    (user-error "This is not a shpool vterm buffer"))
  (let* ((name shpool--session-name)
         (directory default-directory)
         (command (shpool--attach-command name)))
    (unless (assoc name (shpool--parse))
      (user-error "Cannot find live shpool session %s" name))
    (let ((kill-buffer-query-functions
           (remq 'process-kill-buffer-query-function kill-buffer-query-functions)))
      (unless (kill-buffer (current-buffer))
        (user-error "Could not close the shpool buffer")))
    (let ((default-directory directory))
      (pop-to-buffer-same-window (shpool--open-terminal name command)))))

;;;###autoload
(defun shpool-kill (name)
  "End shpool session NAME and close its buffer."
  (interactive (list (shpool--read-name "Kill shell: " t)))
  (call-process shpool-program nil nil nil "kill" name)
  (remhash name shpool--agent-states)
  (when-let ((buf (get-buffer (shpool--buffer-name name))))
    (let ((kill-buffer-query-functions nil))
      (kill-buffer buf))))

;;;###autoload
(defun shpool-reattach-all ()
  "Create a buffer for every live session that does not have one."
  (interactive)
  (dolist (row (shpool--parse))
    (let ((name (car row)))
      (unless (get-buffer (shpool--buffer-name name))
        (shpool--open-terminal name (shpool--attach-command name))))))

;;;; Temporary sessions

(defcustom shpool-temp-file
  (expand-file-name "shpool-el/recipes"
                    (or (getenv "XDG_CONFIG_HOME") "~/.config"))
  "File of `shpool-temp' recipes, one \"NAME: COMMAND\" per line.
NAME prefixes the session name (NAME-1, NAME-2, ...).  COMMAND is
typed into the new session's shell.  A NAME on several lines types
each COMMAND in order, `shpool-temp-line-delay' seconds apart, which
suits scripts that open a container shell.  Blank lines and lines
starting with # are ignored.  The file is read on every use.

End a command with \"&& exit\" to close that shell when it finishes;
once every level has exited, the session ends.  Example:

  # one command
  claude: cd ~/src/app && devcontainer exec --workspace-folder . claude && exit
  # two steps: open a container shell, then run claude in it
  box: cd ~/src/app && ./dev-container.sh && exit
  box: claude --model opus --permission-mode auto && exit"
  :type 'file)

(defun shpool--temp-recipes ()
  "Read `shpool-temp-file' as ((NAME COMMAND...) ...), in file order."
  (unless (file-readable-p shpool-temp-file)
    (user-error "No recipes yet; create %s (M-x shpool-temp-edit-recipes)"
                shpool-temp-file))
  (let (recipes)
    (dolist (line (with-temp-buffer
                    (insert-file-contents shpool-temp-file)
                    (split-string (buffer-string) "\n")))
      (when (string-match
             "\\`[ \t]*\\([^#: \t][^:]*?\\)[ \t]*:[ \t]*\\(.*?\\)[ \t]*\\'" line)
        (let* ((name (match-string 1 line))
               (command (match-string 2 line))
               (recipe (assoc name recipes)))
          (cond ((string-empty-p command))
                (recipe (setcdr recipe (append (cdr recipe) (list command))))
                (t (push (list name command) recipes))))))
    (or (nreverse recipes)
        (user-error "No \"NAME: COMMAND\" lines in %s" shpool-temp-file))))

;;;###autoload
(defun shpool-temp-edit-recipes ()
  "Open `shpool-temp-file'."
  (interactive)
  (make-directory (file-name-directory shpool-temp-file) t)
  (find-file shpool-temp-file))

(defcustom shpool-temp-line-delay 2
  "Seconds to wait before typing each line of a `shpool-temp' recipe."
  :type 'number)

(defun shpool--temp-name (prefix)
  "Return the first free PREFIX-N, scoped to the local project when present."
  (let ((prefix (concat (shpool--project-prefix)
                        (replace-regexp-in-string "[^[:alnum:]_.-]+" "-" prefix)))
        (taken (cl-loop for row in (shpool--parse)
                        append (list (car row) (shpool--label row))))
        (n 1))
    (while (let ((name (format "%s-%d" prefix n)))
             (or (member name taken) (get-buffer (shpool--buffer-name name))))
      (cl-incf n))
    (format "%s-%d" prefix n)))

(defun shpool--type-lines (buffer lines)
  "Type LINES into BUFFER's terminal, one every `shpool-temp-line-delay'."
  (when lines
    (run-at-time shpool-temp-line-delay nil
                 (lambda ()
                   (let ((proc (get-buffer-process buffer)))
                     (when (process-live-p proc)
                       (process-send-string proc (concat (car lines) "\r"))
                       (shpool--type-lines buffer (cdr lines))))))))

;;;###autoload
(defun shpool-temp (recipe &optional edit)
  "Start a new session and type the lines of RECIPE into it.
RECIPE is (NAME COMMAND...) from `shpool-temp-file'; with only one
recipe, it is used without asking.  With prefix argument EDIT, edit
the last command first, e.g. to add --resume or other claude flags."
  (interactive
   (let ((recipes (shpool--temp-recipes)))
     (list (if (cdr recipes)
               (assoc (completing-read "Recipe: " recipes nil t) recipes)
             (car recipes))
           current-prefix-arg)))
  (let* ((lines (cdr recipe))
         (lines (if edit
                    (append (butlast lines)
                            (list (read-string "Command: " (car (last lines)))))
                  lines))
         (name (shpool--temp-name (car recipe))))
    (shpool--type-lines
     (shpool--display (shpool--open-terminal name (shpool--attach-command name)))
     lines)))

;;;; Session list buffer

(defvar shpool--list-buffer nil
  "Shared session list buffer, even if renamed.")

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
        [("Name" 20 t) ("Agent" 8 t) ("Title" 32 t) ("Status" 14 t)
         ("Started" 28 t) ("Buffer" 0 nil)])
  (setq tabulated-list-sort-key '("Name"))
  (add-hook 'tabulated-list-revert-hook #'shpool-list--refresh nil t)
  (tabulated-list-init-header))

(defun shpool--session-title (name)
  "Return the last terminal title seen in session NAME's buffer, or \"\"."
  (let ((buf (get-buffer (shpool--buffer-name name))))
    (or (and buf (buffer-local-value 'shpool--title buf)) "")))

(defun shpool-list--refresh ()
  "Reload `tabulated-list-entries', applying `shpool-list-filter'."
  (setq tabulated-list-entries
        (cl-loop for (name started status display) in (shpool--parse)
                 for buf = (get-buffer (shpool--buffer-name name))
                 for title = (shpool--session-title name)
                 for agent = (shpool--agent-label name)
                 when (or (null shpool-list-filter)
                          (string-match-p shpool-list-filter
                                          (concat display " " agent " " title " " status)))
                 collect (list name (vector display agent title status started
                                            (if buf (buffer-name buf) ""))))))

;;;###autoload
(defun shpool-list ()
  "Refresh and show the shared shpool session list.
RET attach, / filter, k kill, c new, g refresh, q quit."
  (interactive)
  (unless (buffer-live-p shpool--list-buffer)
    (setq shpool--list-buffer (get-buffer-create "*shpool*")))
  (let ((directory default-directory))
    (with-current-buffer shpool--list-buffer
      (unless (derived-mode-p 'shpool-list-mode)
        (shpool-list-mode))
      (setq default-directory directory)
      (revert-buffer))
    (pop-to-buffer shpool--list-buffer
                   '(display-buffer-reuse-window display-buffer-same-window))))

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

;;;; Helm

(defvar helm-map)
(declare-function helm "ext:helm-core" (&rest plist))
(declare-function helm-make-source "ext:helm-source" (name class &rest args))
(declare-function helm-marked-candidates "ext:helm-core" (&rest args))
(declare-function helm-exit-and-execute-action "ext:helm-core" (action))

(defun shpool--helm-candidates (sessions width &optional prefix)
  "Return (DISPLAY . NAME) pairs for SESSIONS, in order.
Hide PREFIX in the display and pad short names to WIDTH."
  (mapcar (lambda (row)
            (pcase-let ((`(,name ,_started ,status . ,_) row))
              (cons (concat (truncate-string-to-width
                             (shpool--label row prefix) width nil ?\s)
                            "  "
                            (truncate-string-to-width
                             (shpool--agent-label name) 7 nil ?\s)
                            "  "
                            (propertize status 'face 'shadow)
                            "  "
                            (shpool--session-title name))
                    name)))
          sessions))

(defun shpool--helm-kill (_candidate)
  "Kill the marked sessions, or the selected one, after confirming."
  (let ((names (helm-marked-candidates :all-sources t)))
    (when (y-or-n-p (if (cdr names)
                        (format "Kill %d shells and everything running in them? "
                                (length names))
                      (format "Kill shell %s and everything running in it? "
                              (car names))))
      (mapc #'shpool-kill names))))

(defun shpool-helm-run-kill ()
  "Kill the marked sessions from `shpool-helm'."
  (interactive)
  (helm-exit-and-execute-action #'shpool--helm-kill))

(defvar-keymap shpool-helm-map
  :doc "Keymap for `shpool-helm'; its parent is set to `helm-map' on use."
  "M-D" #'shpool-helm-run-kill)

(defun shpool-popup (name)
  "Visit NAME in a reusable bottom window without switching perspectives."
  (let* ((origin (or (window-parameter nil 'shpool-origin) (selected-window)))
         (shpool-display-buffer-action
          `((display-buffer-in-side-window)
            (side . bottom) (slot . 75) (window-height . 0.4)
            (window-parameters . ((shpool-origin . ,origin))))))
    (prog1 (shpool name)
      (set-frame-parameter nil 'shpool-last-popup name))))

(defun shpool--popup-window ()
  "Return this frame's shpool popup window, if present."
  (cl-find-if (lambda (w) (window-parameter w 'shpool-origin))
              (window-list nil 'nomini)))

;;;###autoload
(defun shpool-dismiss-popup ()
  "Close the shpool popup on this frame and return to its original window."
  (interactive)
  (when-let* ((popup (shpool--popup-window))
              (origin (window-parameter popup 'shpool-origin)))
    (delete-window popup)
    (when (window-live-p origin)
      (select-window origin))))

(defun shpool--scratch (fresh)
  "Toggle the editing project's scratch shell, or open a FRESH numbered one."
  (let* ((origin (window-parameter nil 'shpool-origin))
         ;; A popup's shell may have changed directories since it opened.
         (default-directory
          (if (window-live-p origin)
              (buffer-local-value 'default-directory (window-buffer origin))
            default-directory))
         (popup (shpool--popup-window))
         (name (if fresh
                   (shpool--temp-name "scratch")
                 (shpool--resolve-name
                  (concat (shpool--project-prefix) "scratch") (shpool--parse)))))
    (if (and (not fresh) popup
             (equal name (buffer-local-value 'shpool--session-name
                                             (window-buffer popup))))
        (shpool-dismiss-popup)
      (shpool-popup name))))

;;;###autoload
(defun shpool-scratch ()
  "Toggle the project's scratch popup, using global scratch outside projects."
  (interactive)
  (shpool--scratch nil))

;;;###autoload
(defun shpool-scratch-new ()
  "Open a fresh numbered scratch popup in the current project or directory."
  (interactive)
  (shpool--scratch t))

(declare-function persp-names "ext:perspective" ())
(declare-function persp-switch "ext:perspective" (name &optional norecord))

(defun shpool-visit-perspective (name)
  "Visit NAME in its matching perspective, prompting if there is no match."
  (unless (bound-and-true-p persp-mode)
    (user-error "Enable persp-mode to switch perspectives"))
  (let* ((display (shpool--label (assoc name (shpool--parse))))
         (id (and (string-match "\\`\\([^:]+\\):" display) (match-string 1 display)))
         (names (persp-names))
         (target (if (member id names) id
                   (completing-read (format "Perspective for %s: " name) names nil t))))
    (when (member target names)
      (shpool-dismiss-popup)
      (persp-switch target)
      (shpool name))))

(defconst shpool-helm-actions
  '(("Attach" . shpool)
    ("Visit in popup" . shpool-popup)
    ("Switch to project perspective" . shpool-visit-perspective)
    ("Move to project" . shpool-move-to-project)
    ("Remove from project" . shpool-remove-from-project)
    ("Kill session(s) `M-D'" . shpool--helm-kill)
    ("Open session list" . (lambda (_) (shpool-list))))
  "Actions offered for sessions in `shpool-helm'.")

(defun shpool--needs-attention-p (row)
  "Return non-nil if session ROW has an unseen completion."
  (equal (shpool--agent-state (car row)) "done"))

;;;###autoload
(defun shpool-next-attention ()
  "Visit the first unseen completion in global `shpool-helm' order.
Use a popup for other projects and keep using it until dismissed."
  (interactive)
  (let* ((groups (shpool--sessions-by-use))
         (next (cl-find-if #'shpool--needs-attention-p
                           (append (car groups) (cdr groups)))))
    (if next
        (let ((prefix (shpool--project-prefix)))
          (if (and prefix (string-prefix-p prefix (shpool--label next))
                   (not (window-parameter nil 'shpool-origin)))
              (shpool (car next))
            (shpool-popup (car next)))
          (shpool--clear-seen-done))
      (message "No unseen agent completions"))))

;;;###autoload
(defun shpool-helm (&optional prefix popup)
  "Pick a shpool session with helm.
The global picker puts unseen completions first.  Otherwise sessions
with a buffer here come first in most-recently-used order, followed
by sessions without one.  RET attaches, M-D kills the marked
sessions, TAB lists other actions.  Input that matches no session can
be used to create a new one.  With PREFIX, show and create only
sessions under that prefix, using short names.  With POPUP, RET
visits both new and existing sessions in a bottom window."
  (interactive)
  (unless (require 'helm nil t)
    (user-error "`shpool-helm' needs the helm package"))
  (set-keymap-parent shpool-helm-map helm-map)
  (let* ((groups (shpool--sessions-by-use prefix))
         (rows (append (car groups) (cdr groups)))
         (promoted (lambda (row)
                     (and (null prefix) (shpool--needs-attention-p row))))
         (done (cl-remove-if-not promoted rows))
         (width (apply #'max 4
                       (cl-loop for row in rows
                                collect (string-width (shpool--label row prefix)))))
         (actions (if popup
                      (append (list (cadr shpool-helm-actions) (car shpool-helm-actions))
                              (cddr shpool-helm-actions))
                    shpool-helm-actions))
         (source (lambda (title sessions)
                   (helm-make-source title 'helm-source-sync
                     :candidates (shpool--helm-candidates sessions width prefix)
                     :action actions
                     :keymap shpool-helm-map))))
    (helm :sources
          (delq nil
                (list (when done
                        (funcall source (format "Needs attention (%d)" (length done)) done))
                      (funcall source "Connected" (cl-remove-if promoted (car groups)))
                      (funcall source "Not connected" (cl-remove-if promoted (cdr groups)))
                      (helm-make-source "Create session" 'helm-source-dummy
                        :action (lambda (name)
                                  (funcall (if popup #'shpool-popup #'shpool)
                                           (shpool--resolve-name (concat prefix name) (shpool--parse)))))))
          :prompt (concat (when popup "Popup ") (if prefix (format "Shell %s " prefix) "Shell: "))
          :buffer "*helm shpool*")))

;;;###autoload
(defun shpool-helm-project ()
  "Pick or create a shell by short name, using global Helm outside projects."
  (interactive)
  (shpool-helm (shpool--project-prefix)))

;;;###autoload
(defun shpool-helm-popup ()
  "Pick or create a global session in a popup."
  (interactive)
  (shpool-helm nil t))

;;;###autoload
(defun shpool-helm-project-popup ()
  "Pick or create a project session in a popup, falling back to global."
  (interactive)
  (shpool-helm (shpool--project-prefix) t))

;;;###autoload
(defun shpool-toggle-popup ()
  "Toggle this frame's last popup, or pick a session if it is gone."
  (interactive)
  (let ((name (frame-parameter nil 'shpool-last-popup)))
    (cond ((shpool--popup-window) (shpool-dismiss-popup))
          ((and name (assoc name (shpool--parse))) (shpool-popup name))
          (t (shpool-helm-popup)))))

(provide 'shpool)
;;; shpool.el ends here
