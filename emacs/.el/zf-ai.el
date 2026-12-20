;;; zf-ai.el --- AI backends -*- lexical-binding: t; -*-

(use-package gptel
  :ensure t)

(defun zf/use-ollama ()
  "use ollama"
  (interactive)
  (setq
   gptel-backend (gptel-make-ollama "Ollama"
                   :host "localhost:11434"
                   :stream t
                   :models
                   ;; '(deepseek-r1:14b)
                   '(gemma3:14b)
                   )))

(defun zf/use-gemini ()
  "use gemini"
  (interactive)
  (setq
   gptel-model 'gemini-2.5-flash
   gptel-backend (gptel-make-gemini "Gemini"
                   :key (getenv "GEMINI_API_KEY")
                   :stream t)))

(provide 'zf-ai)
