;;; zf-project.el --- Project navigation -*- lexical-binding: t; -*-

(require 'project)
(setq project-switch-commands #'project-dired)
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

(defun zf/project-perspective (dir)
  "Open DIR in its own Perspective."
  (interactive (list (project-prompt-project-dir)))
  (persp-switch (file-name-nondirectory (directory-file-name dir)))
  (dired dir))

(provide 'zf-project)
