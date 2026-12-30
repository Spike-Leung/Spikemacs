;;; init-completion.el --- Interactive completion in buffers -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:


(setq tab-always-indent 'complete)

;; ignore case-sensitively
(setq-default case-fold-search t)
(setq completion-ignore-case t)
(setq read-buffer-completion-ignore-case t)
(setq read-file-name-completion-ignore-case t)
(setq minibuffer-history-case-insensitive-variables t)


;;; hippie-expand

(keymap-global-set "M-/" 'hippie-expand)
(setq hippie-expand-try-functions-list
      '(try-complete-file-name-partially
        try-complete-file-name
        try-expand-all-abbrevs
        try-expand-dabbrev
        try-expand-dabbrev-visible
        try-expand-dabbrev-all-buffers
        try-expand-dabbrev-from-kill
        try-complete-lisp-symbol-partially
        try-complete-lisp-symbol
        try-expand-line))



(use-package corfu
  :defer nil
  :hook
  ((after-init . global-corfu-mode)
   (eshell-mode . (lambda () (setq-local corfu-auto nil))))
  :custom
  (corfu-auto-delay 0.85)
  (corfu-popupinfo-delay '(1.25 . 0.25))
  (corfu-preview-current nil)
  :config
  (setq-default corfu-auto t
	        corfu-quit-no-match t)
  (corfu-popupinfo-mode)

  ;; Sort by input history (no need to modify `corfu-sort-function').
  (with-eval-after-load 'savehist
    (corfu-history-mode 1)
    (add-to-list 'savehist-additional-variables 'corfu-history)))

;; Make Corfu also work in terminals, without disturbing usual behaviour in GUI
(use-package corfu-terminal
  :after (corfu)
  :defer nil
  :unless (display-graphic-p)
  :config (corfu-terminal-mode))



;;; cape.el - Completion At Point Extensions
;; https://github.com/minad/cape

(use-package cape
  :bind
  ((:map corfu-map
         ("M-p" . cape-prefix-map)))
  :init
  ;; Add to the global default value of `completion-at-point-functions' which is
  ;; used by `completion-at-point'.  The order of the functions matters, the
  ;; first function returning a result wins.  Note that the list of buffer-local
  ;; completion functions takes precedence over the global list.
  (add-hook 'completion-at-point-functions #'cape-dabbrev)
  (add-hook 'completion-at-point-functions #'cape-file)
  (add-hook 'completion-at-point-functions #'cape-keyword)
  (add-hook 'completion-at-point-functions #'cape-elisp-symbol)
  (add-hook 'completion-at-point-functions #'cape-elisp-block)
  (add-hook 'completion-at-point-functions #'cape-abbrev)
  (add-hook 'completion-at-point-functions #'cape-history)
  :custom
  (cape-dabbrev-buffer-function 'cape-text-buffers))



(use-package kind-icon
  :after corfu
  :config
  (add-to-list 'corfu-margin-formatters #'kind-icon-margin-formatter))


(provide 'init-completion)
;;; init-completion.el ends here
