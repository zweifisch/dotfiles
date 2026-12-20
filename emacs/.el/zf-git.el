;;; zf-git.el --- Personal git configuration -*- lexical-binding: t; -*-

(defun zf/github-pr-list (&rest filters)
  "Pick a pull request using gh list FILTERS."
  (let* ((reviews
          (with-temp-buffer
            (unless (zerop (apply #'process-file "gh" nil t nil "pr" "list"
                                  "--json" "number,title,headRefName,createdAt" filters))
              (user-error "gh pr list failed: %s" (string-trim (buffer-string))))
            (goto-char (point-min))
            (json-parse-buffer :array-type 'list :object-type 'alist)))
         (rows (mapcar (lambda (pr)
                         (cons (format "#%d  %s  [%s]  %s"
                                       (alist-get 'number pr) (alist-get 'title pr)
                                       (alist-get 'headRefName pr)
                                       (zf/utc-to-local-time (alist-get 'createdAt pr)))
                               (number-to-string (alist-get 'number pr))))
                       reviews)))
    (unless rows (user-error "No matching pull requests"))
    (let* ((row (completing-read "Pull request: " rows nil t))
           (id (cdr (assoc row rows))))
      (unless id (user-error "Select a pull request"))
      (if (equal "Checkout" (completing-read "Action: " '("View" "Checkout") nil t nil nil "View"))
          (start-process "gh-checkout" "*gh-checkout*" "gh" "pr" "checkout" id)
        (start-process "gh-view" nil "gh" "pr" "view" "--web" id)))))

(defun zf/github-prs ()
  (interactive)
  (pcase (completing-read "PR list: " '("Review requests" "My open PRs" "All open PRs") nil t)
    ("Review requests" (zf/github-pr-list "--search" "review-requested:@me"))
    ("My open PRs" (zf/github-pr-list "--author" "@me"))
    ("All open PRs" (zf/github-pr-list))))

(defun zf/github-my-prs ()
  (interactive)
  (zf/github-pr-list "--author" "@me" "--state" "all"))

(defalias 'zf/helm-github-prs #'zf/github-prs)
(defalias 'zf/helm-github-my-prs #'zf/github-my-prs)

(defun zf/gh-pr-view-at-point ()
  "Run 'gh pr view --web' on the number at point."
  (interactive)
  (let ((number (number-at-point)))
    (if number
        (let ((command (format "gh pr view --web %d" number)))
          (message "Running: %s" command)
          (start-process "gh-pr-view" nil "gh" "pr" "view" "--web" (number-to-string number)))
      (message "No number found at point"))))

(use-package diff-hl
  :ensure t
  :config
  (global-diff-hl-mode)
  (diff-hl-flydiff-mode)
  (evil-define-key 'normal 'global
    (kbd "g n") #'diff-hl-next-hunk
    (kbd "g p") #'diff-hl-previous-hunk)
  (add-hook 'magit-post-refresh-hook 'diff-hl-magit-post-refresh))

(provide 'zf-git)
