;;; zf-project.el --- Project navigation -*- lexical-binding: t; -*-

(require 'project)
(setq project-switch-commands #'zf/open-project-perspective)
(defvar zf/git-grep-p t)

(defun zf/use-git-grep ()
  "Toggle Git grep versus ripgrep for the leader g binding."
  (interactive)
  (setq zf/git-grep-p (not zf/git-grep-p))
  (message "Project search: %s" (if zf/git-grep-p "git grep" "ripgrep")))

(defun zf/project-search ()
  (interactive)
  (if (and zf/git-grep-p (locate-dominating-file default-directory ".git"))
      (consult-git-grep)
    (consult-ripgrep)))

(defun zf/project-recent-file ()
  (interactive)
  (let* ((root (project-root (project-current t)))
         (files (seq-filter (lambda (file) (string-prefix-p root file)) recentf-list)))
    (unless files (user-error "No recent files under %s" root))
    (find-file (completing-read "Recent project file: " files nil t))))

(defun zf/project-other-buffer ()
  (interactive)
  (let* ((project (project-current))
         (buffers (and project (project-buffers project))))
    (switch-to-buffer
     (or (seq-find (lambda (buf) (and (not (eq buf (current-buffer)))
                                      (memq buf buffers))) (buffer-list))
         (other-buffer)))))

(defun zf/project-workspace-name (root)
  "Use a short name unless another saved project has the same basename."
  (let* ((dir (directory-file-name (abbreviate-file-name root)))
         (name (file-name-nondirectory dir)))
    (if (or (equal name persp-initial-frame-name)
            (seq-some (lambda (other)
                        (let ((path (directory-file-name other)))
                          (and (equal name (file-name-nondirectory path))
                               (not (equal dir (abbreviate-file-name path))))))
                      (project-known-project-roots)))
        dir
      name)))

(defun zf/open-project-perspective ()
  "Restore the selected project's workspace, opening Dired on first visit."
  (interactive)
  (let* ((root (project-root (project-current t)))
         (name (zf/project-workspace-name root))
         (existing (member name (persp-names))))
    (persp-switch name)
    (unless existing (dired root))))

(defun zf/switch-open-project ()
  "Switch to a workspace or a project with an open file or Dired buffer."
  (interactive)
  (let ((names (persp-names))
        (seen (make-hash-table :test #'equal))
        projects)
    ;; Include projects opened directly, without going through project-switch-project.
    (dolist (buf (buffer-list))
      (with-current-buffer buf
        (when (and (or buffer-file-name (derived-mode-p 'dired-mode))
                   default-directory (not (file-remote-p default-directory))
                   (not (gethash default-directory seen)))
          (puthash default-directory t seen)
          (when-let* ((project (project-current nil default-directory))
                      (root (project-root project))
                      (name (zf/project-workspace-name root)))
            (unless (or (member name names) (assoc name projects))
              (push (cons name buf) projects))))))
    (let* ((last (persp-last))
           (choice (completing-read "Open project or workspace: "
                                    (append names (mapcar #'car projects))
                                    nil nil nil nil (and last (persp-name last))))
           (buffer (cdr (assoc choice projects))))
      (persp-switch choice)
      (when (buffer-live-p buffer) (switch-to-buffer buffer)))))

(provide 'zf-project)
