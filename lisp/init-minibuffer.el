;;; init-minibuffer.el --- Minibuffer related -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:



(setq enable-recursive-minibuffers t ; 允許 minibuffer 嵌套
      ;; 當 minibuffer-depth-indicate-mode 有默認值時，會顯示 (default default-value)
      ;; 這個設置將其變成 (default-value)
      minibuffer-default-prompt-format " [%s]")

;; 顯示嵌套的 minibuffer 層級
(minibuffer-depth-indicate-mode 1)
;; 當有輸入時，不顯示默認值
(minibuffer-electric-default-mode 1)

;; `find-file' 時如果直接輸入新的路徑，shadow 原來默認的路徑
(file-name-shadow-mode 1)

;; 避免 curosr 移動到 minibuffer prompt
(add-hook 'minibuffer-setup-hook #'cursor-intangible-mode)
(setq minibuffer-prompt-properties
      '(read-only t cursor-intangible t face minibuffer-prompt))

;; 讓 crm-prompt 顯示暗一些，和 prompt 區分開
(setq crm-prompt (format "%s %%p" (propertize "[%d]" 'face 'shadow)))

(if (boundp 'use-short-answers)
    (setq use-short-answers t)
  (fset 'yes-or-no-p 'y-or-n-p))



(use-package consult
  :defer t
  :bind (([remap switch-to-buffer]              . consult-buffer)
         ([remap imenu]                         . consult-imenu)
         ([remap bookmark-jump]                 . consult-bookmark)
         ([remap switch-to-buffer-other-window] . consult-buffer-other-window)
         ([remap switch-to-buffer-other-frame]  . consult-buffer-other-frame)
         ([remap goto-line]                     . consult-goto-line)
         ([remap yank-pop]                      . consult-yank-from-kill-ring)
         ("M-?"                                 . sanityinc/consult-ripgrep-at-point))
  :config
  (defmacro sanityinc/no-consult-preview (&rest cmds)
    `(consult-customize ,@cmds :preview-key "M-P"))

  (sanityinc/no-consult-preview
   consult-buffer
   consult-ripgrep
   consult-git-grep
   consult-grep
   consult-bookmark
   consult-recent-file
   consult-xref)

  (when (executable-find "rg")
    (defun sanityinc/consult-ripgrep-at-point (&optional dir initial)
      (interactive (list current-prefix-arg
			 (when-let ((s (symbol-at-point)))
                           (symbol-name s))))
      (consult-ripgrep dir initial))
    (sanityinc/no-consult-preview sanityinc/consult-ripgrep-at-point)))



(use-package embark
  :hook (after-init . embark-auto-prefix-help-mode)
  :diminish embark-auto-prefix-help-mode
  :after (vertico)
  :bind
  (("C-." . embark-act)
   ("M-." . embark-dwim)
   ("C-h B" . embark-bindings)) ;; alternative for `describe-bindings'
  :config
  (keymap-set embark-general-map "W" #'spike-leung/webjump-symbol-at-point)
  (keymap-set embark-region-map "W" #'spike-leung/webjump-symbol-at-point)
  (keymap-set embark-region-map "H" #'spike-leung/handian--query)
  (keymap-set embark-url-map "D" #'spike-leung/embark--browse-url-domain)
  (add-to-list 'vertico-multiform-categories '(embark-keybinding grid))
  (setq prefix-help-command #'embark-prefix-help-command
        embark-auto-prefix-help-delay 5
        ;; 默認不彈出 Embark Actions 菜單，可以通過 C-h 喚醒
        embark-indicators '(embark-minimal-indicator
                            embark-highlight-indicator
                            embark-isearch-highlight-indicator))

  (defun spike-leung/embark--url-domain (url)
    "Return scheme://host[:port] for URL, dropping path, query and fragment."
    (let* ((u (url-generic-parse-url url))
           (scheme (or (url-type u) "https"))
           (host (url-host u))
           (port (url-portspec u)))
      (when host
        (format "%s://%s%s/" scheme host (if port
                                             (format ":%s" port) "")))))

  (defun spike-leung/embark--browse-url-domain (url)
    "Open only the domain part of URL in a browser."
    (interactive "sURL: ")
    (browse-url (or (spike-leung/embark--url-domain url) url))))

(use-package embark-consult)



(use-package vertico
  :defer nil
  :init
  (vertico-mode)
  :bind
  (:map vertico-map
        ("C-c C-o" . embark-export)
        ("C-c C-c" . embark-act))
  :config
  ;; use "M-B"(buffer)，"M-V"(vertical), "M-G"(grid) to rotate different views
  (vertico-multiform-mode))

(use-package pinyinlib
  :commands pinyinlib-build-regexp-string)

(use-package orderless
  :defer nil
  :config
  ;; add pinyin match to orderless
  (defun completion--regex-pinyin (str)
    (orderless-regexp (pinyinlib-build-regexp-string str)))

  (add-to-list 'orderless-matching-styles 'completion--regex-pinyin)

  ;; Use Orderless as pattern compiler for consult-grep/ripgrep/find
  ;; see: https://github.com/minad/consult/wiki#use-orderless-as-pattern-compiler-for-consult-grepripgrepfind
  (defun consult--orderless-regexp-compiler (input type &rest _config)
    (setq input (cdr (orderless-compile input)))
    (cons
     (mapcar (lambda (r) (consult--convert-regexp r type)) input)
     (lambda (str) (orderless--highlight input t str))))
  (setq consult--regexp-compiler #'consult--orderless-regexp-compiler)

  ;; Ensure that the $ regexp works with consult-buffer
  ;; see: https://github.com/minad/consult/wiki#minads-orderless-configuration
  (defun +orderless--consult-suffix ()
    "Regexp which matches the end of string with Consult tofu support."
    (if (boundp 'consult--tofu-regexp)
        (concat consult--tofu-regexp "*\\'")
      "\\'"))

  ;; Recognizes the following patterns:
  ;; * .ext (file extension)
  ;; * regexp$ (regexp matching at end)
  (defun +orderless-consult-dispatch (word _index _total)
    (cond
     ;; Ensure that $ works with Consult commands, which add disambiguation suffixes
     ((string-suffix-p "$" word)
      `(orderless-regexp . ,(concat (substring word 0 -1) (+orderless--consult-suffix))))
     ;; File extensions
     ((and (or minibuffer-completing-file-name
               (derived-mode-p 'eshell-mode))
           (string-match-p "\\`\\.." word))
      `(orderless-regexp . ,(concat "\\." (substring word 1) (+orderless--consult-suffix))))))

  ;; Define orderless style with initialism by default
  (orderless-define-completion-style +orderless-with-initialism
    (orderless-matching-styles '(orderless-initialism orderless-literal orderless-regexp)))

  ;; Certain dynamic completion tables (completion-table-dynamic) do not work
  ;; properly with orderless. One can add basic as a fallback.  Basic will only
  ;; be used when orderless fails, which happens only for these special
  ;; tables. Also note that you may want to configure special styles for special
  ;; completion categories, e.g., partial-completion for files.
  (setq completion-styles '(orderless basic)
        completion-category-defaults nil
        ;;; Enable partial-completion for files.
        ;;; Either give orderless precedence or partial-completion.
        ;;; Note that completion-category-overrides is not really an override,
        ;;; but rather prepended to the default completion-styles.
        ;; completion-category-overrides '((file (styles orderless partial-completion))) ;; orderless is tried first
        completion-category-overrides '((file (styles partial-completion)) ;; partial-completion is tried first
                                        ;; enable initialism by default for symbols
                                        (command (styles +orderless-with-initialism))
                                        (variable (styles +orderless-with-initialism))
                                        (symbol (styles +orderless-with-initialism)))
        orderless-component-separator #'orderless-escapable-split ;; allow escaping space with backslash!
        ;; Emacs 31: partial-completion behaves like substring
        completion-pcm-leading-wildcard t
        orderless-style-dispatchers (list #'+orderless-consult-dispatch
                                          #'orderless-kwd-dispatch
                                          #'orderless-affix-dispatch)))

;; Enable rich annotations using the Marginalia package
(use-package marginalia
  :defer nil
  :config
  (marginalia-mode))



;; Persist history over Emacs restarts. Vertico sorts by history position.
(use-package savehist
  :hook (after-init . savehist-mode)
  :config
  (setq-default history-length 1000))



;; 也许有帮助的文章： https://sachachua.com/blog/2026/03/emacs-lisp-defvar-keymap-hints-for-which-key/
(use-package which-key
  :diminish
  :hook (after-init . which-key-mode)
  :custom
  (which-key-max-description-length nil)
  ;; 這個提示我很少用到，而且它會影响輸入實際的快捷鍵
  (which-key-use-C-h-commands nil))



(provide 'init-minibuffer)
;;; init-minibuffer.el ends here
