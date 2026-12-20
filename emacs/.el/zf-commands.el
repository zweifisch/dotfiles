;;; zf-commands.el --- Personal commands configuration -*- lexical-binding: t; -*-

(defun rfc-at-point ()
  (interactive)
  (save-excursion
    (let ((rfc (read-string
                 "rfc: "
                 (replace-regexp-in-string "[^0-9]*" "" (thing-at-point 'word)))))
      (rfc-open rfc))))

(defun rfc-view ()
  (interactive)
  (save-excursion
    (let ((rfc (read-string "rfc: ")))
      (rfc-open rfc))))

(defun rfc-open (number)
  (let* ((txt (format "/usr/share/doc/RFC/links/rfc%s.txt" number))
         (gz (concat txt ".gz")))
    (cond ((file-readable-p txt) (find-file txt))
          ((file-readable-p gz) (find-file gz)))))

(defun search-google-at-point ()
  (interactive)
  (save-excursion
    (let ((keywords (thing-at-point 'line)))
      (browse-url-xdg-open (concat "https://www.google.com/search?q=" keywords)))))

(add-to-list 'auto-mode-alist
             '("/\\(rfc\\|std\\)[0-9]+\\.txt\\'" . rfcview-mode))
(autoload 'rfcview-mode "rfcview" nil t)

(evil-define-key 'normal rfcview-mode-map
  (kbd "TAB") 'rfcview-next-button
  (kbd "RET") 'rfcview-maybe-goto-link)

(defun floating-number-at-point ()
  (when (search-backward-regexp "[^0-9.]" nil 'noerror)
    (goto-char (match-end 0))
    (search-forward-regexp "[0-9.]+" nil 'noerror)
    (string-to-number
     (match-string 0))))

(defun zf/deduct-number-at-point ()
  (interactive)
  (save-excursion
    (let ((num (floating-number-at-point)))
      (zf/deduct-number num))))

(defun zf/deduct-number (num)
  (end-of-line)
  (open-line 1)
  (next-line 1)
  (insert "| 97% | 97.5% | 98% | 98.5% | 100% | 101.5% | 102% | 102.5% | 103% |\n")
  (insert (format "| %0.4f | %0.4f | %0.4f | %0.4f | %0.4f | %0.4f | %0.4f | %0.4f | %0.4f |"
                  (* num 0.97) (* num 0.975) (* num 0.98) (* num 0.985) num (* num 1.015) (* num 1.02) (* num 1.025) (* num 1.03))))

(defun calc-line-at-point ()
  (interactive)
  (save-excursion
    (let ((expr (thing-at-point 'line)))
      (end-of-line)
      (insert (format " = %s" (calc-eval expr))))))

(defun qr-encode-region (start end)
  (interactive "r")
  (let ((buffer "QR"))
    (kill-buffer (get-buffer-create buffer))
    (call-process-region start end "qrencode"
                         nil buffer nil
                         "-t" "utf8" "-s" "6" "-o" "-")
    (switch-to-buffer buffer)))

; (use-package pinentry :ensure t)
(setenv "INSIDE_EMACS" (format "%s,comint" emacs-version))
; (pinentry-start)

(setq ring-bell-function 'ignore)

(defun zf/copy-path ()
  "copy full path of current buffer."
  (interactive)
  (let ((file-name (buffer-file-name)))
    (if file-name
        (progn
          (message file-name)
          (kill-new file-name))
      (error "Buffer not visiting a file"))))

(defun zf/copy-path-with-line-number ()
  "Copy full path of current buffer with current line number."
  (interactive)
  (let ((file-name (buffer-file-name))
        (line-number (line-number-at-pos)))
    (if file-name
        (let ((full-path (format "%s:%d" file-name line-number)))
          (message full-path)
          (kill-new full-path))
      (error "Buffer not visiting a file"))))

(defun zf/copy-relative-path-with-line-number ()
  "Copy the path of the current buffer relative to the project root
with the current line number. If not in a project, copy the full
path."
  (interactive)
  (let ((file-name (buffer-file-name))
        (line-number (line-number-at-pos)))
    (if file-name
        (let* ((project-root (when-let* ((project (project-current))) (project-root project)))
               (path-to-copy (if project-root
                                 (file-relative-name file-name project-root)
                               file-name))
               (full-path (format "%s:%d" path-to-copy line-number)))
          (message full-path)
          (kill-new full-path))
      (error "Buffer not visiting a file"))))

(setq require-final-newline nil)

(defun zf/ob-copy-src-block ()
  "Copy current org src block contents to clipboard."
  (interactive)
  (let ((info (org-babel-get-src-block-info 'light)))
    (when info
      (kill-new (nth 1 info))
      (message "Src block copied to clipboard"))))

(defun zf/kill-all()
  "Kill all other buffers."
  (interactive)
  (mapc 'kill-buffer 
        (delq (current-buffer) 
              (cl-remove-if-not #'buffer-file-name (buffer-list)))))

(defun zf/kill-buffers (regexp)
  "Kill buffers matching REGEXP without asking for confirmation."
  (interactive "sKill buffers matching this regular expression: ")
  (kill-matching-buffers regexp nil t))

(defun zf/copy-markdown-code-block ()
  "Copy the content of the markdown code block at point to the kill ring."
  (interactive)
  (save-excursion
    (let (start end content)
      ;; Search backward for the beginning of a code block
      (when (not (looking-at "```"))
        (if (re-search-backward "^```" nil t)
            (forward-line 1)  ; Move to the line after the opening backticks
          (error "No code block found before point")))
      ;; Mark the start
      (setq start (point))
      ;; Search forward for the end of the code block
      (if (re-search-forward "^```" nil t)
          (progn
            (beginning-of-line)  ; Move to the beginning of the closing backticks
            (setq end (point))
            (setq content (buffer-substring-no-properties start end))
            (kill-new content)
            (message "Copied to kill ring (%d characters)" (length content)))
        (error "No closing code block found")))))


(defun zf/exec-line-as-sh ()
  "Run the text of the current line as a shell command"
  (interactive)
  (let* ((line (buffer-substring (line-beginning-position) (line-end-position))))
    (end-of-line)
    (newline)
    (insert (shell-command-to-string line))))

(defun zf/exec-line-as-sh-fenced ()
  "Run the current line as a shell command and insert the output in a fenced code block."
  (interactive)
  (let ((line (string-trim (buffer-substring-no-properties
                            (line-beginning-position)
                            (line-end-position)))))
    (if (string-empty-p line)
        (message "No command to run on this line.")
      (save-excursion
        (forward-line)
        (end-of-line)
        (newline)
        (insert "```")
        (newline)
        (insert (string-trim-right (shell-command-to-string line)))
        (newline)
        (insert "```")))))

(defun zf/find-file-at-point-in-right-window ()
  "Open the file at point in a window to the right.
If no window exists to the right, one is created.
If no filename is found at point, a message is displayed."
  (interactive)
  (require 'ffap)
  (let ((filename (ffap-file-at-point)))
    (if filename
        (progn
          (select-window (or (window-in-direction 'right)
                             (split-window-right)))
          (find-file filename))
      (message "No filename found at point."))))

(defun zf/file-at-point ()
  (let* ((fname (thing-at-point 'filename t))
        (start (car (bounds-of-thing-at-point 'filename)))
        (clean-fname (and fname (replace-regexp-in-string "[:].*$" "" fname)))
        (end (and clean-fname (+ start (length clean-fname)))))
    (list clean-fname end)))

(defun zf/find-file-at-point-with-line-in-right-window ()
  "Open the file at point in a window to the right, and go to position if present.
Supports positions in the following formats: \"path:line path(line)\",
\"path:line:col\" and \"path(line,col)\"."
  (interactive)
  (let* ((file (zf/file-at-point))
         (fname (car file))
         (end (cadr file))
         (full-name (expand-file-name fname (org-entry-get nil "pwd" t))))
    (unless fname
      (user-error "File does not exist"))
    (let* ((line-number-pattern ":\\([0-9]+\\)" ) ; path:line format
           (line-number-pattern-alt "(\\([0-9]+\\))") ; path(line) format
           (line-and-column-numbers-pattern ":\\([0-9]+\\):\\([0-9]+\\)") ; path:line:col format
           (line-and-column-numbers-pattern-alt "(\\([0-9]+\\),\\([0-9]+\\))") ; file(line,col) format
           (get-number (lambda (pattern match-number)
                         (save-excursion
                           (goto-char end)
                           (and (re-search-forward pattern (line-end-position) t)
                                (string-to-number (match-string match-number))))))
           (line-number (or (funcall get-number line-and-column-numbers-pattern 1)
                            (funcall get-number line-and-column-numbers-pattern-alt 1)
                            (funcall get-number line-number-pattern 1)
                            (funcall get-number line-number-pattern-alt 1)))
           (column-number (or (funcall get-number line-and-column-numbers-pattern 2)
                              (funcall get-number line-and-column-numbers-pattern-alt 2))))
      (evil-echo "%s, %s"
                 (if line-number (format "line: %s" line-number) "no line")
                 (if column-number (format "column: %s" column-number) "no column"))
      (select-window (or (window-in-direction 'right)
                         (split-window-right)))
      (find-file full-name)
      (when line-number
        (goto-char (point-min))
        (forward-line (1- line-number))
        (when column-number
          (move-to-column (1- column-number)))))))

(define-key evil-normal-state-map "gF" 'zf/find-file-at-point-with-line-in-right-window)

(defun zf/cd-to-path-at-point ()
  "Change `default-directory` to the directory at point if it exists."
  (interactive)
  (let ((path (thing-at-point 'filename t)))
    (if (and path (file-directory-p path))
        (progn
          (setq default-directory (file-name-as-directory (expand-file-name path)))
          (message "Changed directory to: %s" default-directory))
      (message "No valid directory at point."))))

(defun zf/cd-to-project-root ()
  "Change `default-directory` to the root of the project containing the current buffer file."
  (interactive)
  (if buffer-file-name
      (let* ((proj (project-current nil (file-name-directory buffer-file-name))))
        (if proj
            (let ((root (project-root proj)))
              (setq default-directory root)
              (message "Changed directory to project root: %s" root))
          (message "No project found for this buffer.")))
    (message "Current buffer is not visiting a file.")))


(defun zf/utc-to-local-time (utc-string)
  "Convert UTC-STRING to local time string."
  (format-time-string "%Y-%m-%d %H:%M:%S %Z"
                      (encode-time (parse-time-string utc-string))))
(defun zf/json-prettify-current-line ()
  "Extract JSON from the current line, pretty-print it, and show in a separate buffer.
If the line contains a JSON object/array substring, use that; otherwise use the whole line."
  (interactive)
  (let* ((line (buffer-substring-no-properties
                (line-beginning-position)
                (line-end-position)))
         ;; Try to extract first {...} or [...] substring from the line.
         (json-str
          (or
           (when (string-match "\\({.*}\\|\\[.*\\]\\)" line)
             (match-string 0 line))
           (string-trim line)))
         (buf (get-buffer-create "*JSON Pretty*")))
    (condition-case err
        (let* ((obj (json-read-from-string json-str))
               (pretty (with-temp-buffer
                         (insert (json-encode obj))
                         (json-pretty-print-buffer)
                         (buffer-string))))
          (with-current-buffer buf
            (setq buffer-read-only nil)
            (erase-buffer)
            (insert pretty)
            (goto-char (point-min))
            ;; Use our special viewer mode
            (zf/json-pretty-mode))
          (pop-to-buffer buf))
      (error
       (user-error "Could not parse JSON from line: %s"
                   (error-message-string err))))))

(define-derived-mode zf/json-pretty-mode special-mode "JSON-Pretty"
  "Mode for viewing prettified JSON."
  (setq buffer-read-only t))

(defun zf/kill-buffer-and-window ()
  (interactive)
  (kill-this-buffer)
  (when (window-parent)
    (delete-window)))

(define-key zf/json-pretty-mode-map (kbd "q") #'zf/kill-buffer-and-window)

(with-eval-after-load 'evil
  (evil-define-key 'normal zf/json-pretty-mode-map
    (kbd "q") #'zf/kill-buffer-and-window))

(setq evil-symbol-word-search t)

(defun zf/diff-last-commit ()
  (interactive)
  ;; (diff-hl-set-reference-rev "HEAD~1")
  (diff-hl-set-reference-rev-in-project "HEAD~1"))

(defun zf/diff-last-n-commits (n)
  "Prompt for N commits back and set diff-hl reference revision."
  (interactive
   (list (read-number "Compare against HEAD~N (default 1): " 1)))
  (diff-hl-set-reference-rev-in-project
   (format "HEAD~%d" n)))

(defun zf/diff-reset ()
  (interactive)
  ;; (diff-hl-reset-reference-rev)
  (diff-hl-reset-reference-rev-in-project))

(defun zf/elixir-fix-ampersand-syntax ()
  "Make `&` punctuation in Elixir buffers so Evil `*` won't grab it."
  (let ((st (copy-syntax-table (syntax-table))))
    (modify-syntax-entry ?& "." st)
    (set-syntax-table st)))

;; (add-hook 'elixir-mode-hook #'feng/elixir-fix-ampersand-syntax)

(defun zf/markdown-region-to-org (beg end)
  "Convert the region from Markdown to Org using Pandoc."
  (interactive "*r")
  (unless (executable-find "pandoc")
    (user-error "Pandoc is not on Emacs's exec-path"))
  (let ((output (generate-new-buffer " *markdown-to-org*"))
        (stderr (make-temp-file "markdown-to-org-")))
    (unwind-protect
        (let ((status (call-process-region
                       beg end "pandoc" nil (list output stderr) nil
                       "--from=markdown" "--to=org" "--wrap=none")))
          (unless (eql status 0)
            (let ((details (with-temp-buffer
                             (insert-file-contents stderr)
                             (buffer-string))))
              (user-error "Pandoc failed (%s): %s" status details)))
          (atomic-change-group
            (delete-region beg end)
            (goto-char beg)
            (insert-buffer-substring output)))
      (kill-buffer output)
      (delete-file stderr))))

(set-face-attribute 'nobreak-space nil :underline nil)

(provide 'zf-commands)
