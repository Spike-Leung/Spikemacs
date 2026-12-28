;;; init-editing.el --- Day-to-day editing helpers -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:



(keymap-global-set "M-j" 'join-line)
;; Zap *up* to char is a handy pair for zap-to-char
;; see also: https://github.com/cute-jumper/avy-zap
(keymap-global-set "M-Z" 'zap-up-to-char)

;; remap to dwim version
(define-key (current-global-map) [remap capitalize-word] 'capitalize-dwim)
(define-key (current-global-map) [remap downcase-word] 'downcase-dwim)
(define-key (current-global-map) [remap upcase-word] 'upcase-dwim)



;; replace selection when insert
(add-hook 'after-init-hook 'delete-selection-mode)

;; highlight mark region
(add-hook 'after-init-hook 'transient-mark-mode)

;; automatic pairing of delimiters
(add-hook 'after-init-hook 'electric-pair-mode)



(use-package unfill
  :bind ([remap fill-paragraph] . unfill-toggle)
  :init
  (with-eval-after-load 'org
    (keymap-set org-mode-map "M-q" #'unfill-toggle)))



;;; whitespace

(setq-default show-trailing-whitespace nil)

(defun sanityinc/show-trailing-whitespace ()
  "Enable display of trailing whitespace in this buffer."
  (setq-local show-trailing-whitespace t))

(dolist (hook '(prog-mode-hook text-mode-hook conf-mode-hook))
  (add-hook hook 'sanityinc/show-trailing-whitespace))

(use-package whitespace-cleanup-mode
  :diminish whitespace-cleanup-mode
  :hook (after-init . global-whitespace-cleanup-mode))

;; use M-SPC
(keymap-global-set "<remap> <just-one-space>" 'cycle-spacing)



;; better undo
(use-package vundo
  :bind (("C-x u" . vundo)))



(use-package auto-save
  :straight (auto-save
             :type git
             :host github
             :repo "manateelazycat/auto-save"
             :branch "master")
  :hook (after-init . auto-save-enable)
  :config (setq auto-save-idle 10
                auto-save-silent t
                auto-save-delete-trailing-whitespace t))



(use-package whole-line-or-region
  :defer nil
  :diminish whole-line-or-region-local-mode
  :config
  (whole-line-or-region-global-mode 1))



(use-package repeat
  :hook (after-init . repeat-mode)
  :config
  (defvar-keymap spike-leung/paragraph-repeat-map
    :doc "Repeat map for paragraph related commands."
    :repeat t
    "{" #'backward-paragraph
    "}" #'forward-paragraph))



(use-package autorevert
  :diminish
  :hook (after-init . global-auto-revert-mode))



;; Huge files

(use-package so-long
  :diminish
  :hook (after-init . global-so-long-mode))

(use-package vlf)



;; foo_bar -> FOO_BAR -> FooBar -> fooBar -> foo-bar -> Foo_Bar -> foo_bar
(use-package string-inflection :diminish)



;; olivetti 是一款打字机的名字，这个模式会模仿打字机的纸张大小，写作时用
(use-package olivetti
  :diminish
  :custom
  (olivetti-style 'fancy)
  (olivetti-body-width 100)
  (olivetti-margin-width 5)
  :hook (olivetti-mode-on . spike-leung/set-olivetti-fringe-face)
  :config
  (defun spike-leung/set-olivetti-fringe-face (&rest _)
    "Set `olivetti-fringe' to `fringe''s background, fallback to `org-block''s background."
    (let ((bg-margin (face-attribute 'default :background nil))
          (bg-olivetti-fringe (face-attribute 'org-block-begin-line :background nil)))
      (custom-set-faces
       `(margin ((t :background ,bg-margin :foreground ,bg-margin)))
       `(olivetti-fringe ((t :background ,bg-olivetti-fringe :foreground ,bg-olivetti-fringe))))))
  (advice-remove 'spike-leung/themes-load-random #'spike-leung/set-olivetti-fringe-face)
  (advice-add 'spike-leung/themes-load-random :after #'spike-leung/set-olivetti-fringe-face))



(use-package move-dup
  :diminish
  :hook (after-init . move-dup-mode)
  :bind (("M-S-<up>"   . move-dup-move-lines-up)
         ("M-S-<down>"   . move-dup-move-lines-down)
         ("C-c d" . move-dup-duplicate-up)
         ("C-c u" . move-dup-duplicate-down)))



(use-package symbol-overlay
  :after (modus-themes)
  :hook (prog-mode html-mode yaml-mode conf-mode)
  :diminish
  :bind (:map symbol-overlay-mode-map
              ("M-i" . symbol-overlay-put)
              ("M-I" . symbol-overlay-remove-all)
              ("M-n" . symbol-overlay-jump-next)
              ("M-p" . symbol-overlay-jump-prev))
  :config
  (defvar-keymap spike-leung/symbol-overlay-repeat-map
    :doc "Repeat map for `symbol-overlay' related commands."
    :repeat t
    "n" #'symbol-overlay-jump-next
    "p" #'symbol-overlay-jump-prev))



(use-package multiple-cursors
  :bind (("C-<" . mc/mark-previous-like-this)
         ("C->" . mc/mark-next-like-this)
         ("C-+" . mc/skip-to-next-like-this)
         ("C-x C->" . mc/mark-all-like-this))
  :custom (mc/always-run-for-all t))



;; combine symbol-overlay and multiple-cursors to rename symbol
;; see: https://xenodium.com/its-all-up-for-grabs-and-it-compounds
;; (defun ar/mc-mark-all-symbol-overlays ()
;;   "Mark all symbol overlays using multiple cursors."
;;   (interactive)
;;   (mc/remove-fake-cursors)
;;   (when-let* ((overlays (symbol-overlay-get-list 0))
;;               (point (point))
;;               (point-overlay (seq-find
;;                               (lambda (overlay)
;;                                 (and (<= (overlay-start overlay) point)
;;                                      (<= point (overlay-end overlay))))
;;                               overlays))
;;               (offset (- point (overlay-start point-overlay))))
;;     (setq deactivate-mark t)
;;     (mapc (lambda (overlay)
;;             (unless (eq overlay point-overlay)
;;               (mc/save-excursion
;;                (goto-char (+ (overlay-start overlay) offset))
;;                (mc/create-fake-cursor-at-point))))
;;           overlays)
;;     (mc/maybe-multiple-cursors-mode)))



(use-package pinyinlib)

(use-package avy
  :bind (("M-g l" . avy-goto-line)
         ("C-c C-j" . avy-resume)
         :map isearch-mode-map
         ("C-'" . avy-isearch))
  :commands (spike-leung/avy-goto-char-timer)
  :config
  ;; for how to use avy, see: https://karthinks.com/software/avy-can-do-anything/
  ;; after filter, use ? to show dispatch to show all actions
  (setq avy-style 'at-full
        ;; 移除所有的高亮，avy 标记会更突出
        avy-background t
        avy-timeout-seconds 0.8)

  (defun spike-leung/avy-goto-char-timer-re-builder (avy-text)
    "An re-builder for `avy--read-candidates'.AVY-TEXT is the text to match."
    (pinyinlib-build-regexp-string avy-text nil t))

  ;; see: https://emacs-china.org/t/avy-avy-goto-char-timer/20900/2
  ;; make `avy-goto-char-timer' work both for English and Chinese
  ;; I only use `avy-goto-char-timer',
  ;; if you use other avy functions and want to support Chinese,
  ;; try `ace-pinyin'
  (defun spike-leung/avy-goto-char-timer (&optional arg)
    (interactive "P")
    (let ((avy-all-windows (if arg
                               (not avy-all-windows)
                             avy-all-windows)))
      (avy-with avy-goto-char-timer
                (setq avy--old-cands (avy--read-candidates
                                      'spike-leung/avy-goto-char-timer-re-builder))
                (avy-process avy--old-cands)))))



(use-package yasnippet
  :diminish (yas-global-mode yas-minor-mode)
  :hook (after-init . yas-global-mode)
  :config
  ;; ignore backquote-change warning
  (add-to-list 'warning-suppress-types '(yasnippet backquote-change)))

(use-package yasnippet-snippets :requires (yasnippet))
(use-package consult-yasnippet)



(use-package browse-kill-ring
  :bind (("M-Y" . browse-kill-ring))
  :config
  (setq browse-kill-ring-separator "\f"))



;; Don't disable narrowing commands
(put 'narrow-to-region 'disabled nil)
(put 'narrow-to-page 'disabled nil)
(put 'narrow-to-defun 'disabled nil)
;; Don't disable case-change functions
(put 'upcase-region 'disabled nil)
(put 'downcase-region 'disabled nil)



;;; regexp
(use-package re-builder
  :straight nil
  :bind (;; Support a slightly more idiomatic quit binding in re-builder
         ("C-c C-k" . reb-quit)))



;;; puni - Structured editing that supports many major modes out of the box.
(use-package puni
  :disabled
  :init
  ;; The autoloads of Puni are set up so you can enable `puni-mode` or
  ;; `puni-global-mode` before `puni` is actually loaded. Only after you press
  ;; any key that calls Puni commands, it's loaded.
  (puni-global-mode)
  :config
  ;; Suppress certain puni key bindings to avoid clashes, including
  ;; "C-w" is bind to whole-line-or-region
  (dolist (binding '("C-w"))
    (define-key puni-mode-map (read-kbd-macro binding) nil)))



(use-package init-kaomoji
  :straight nil
  :bind (("C-x 8 k" . spike-leung/kaomoji)))



(use-package substitute
  :defer nil
  :config
  ;; If you want a message reporting the matches that changed in the
  ;; given context.  We don't do it by default.
  (add-hook 'substitute-post-replace-functions #'substitute-report-operation)

  ;; Use C-c s as a prefix for all Substitute commands.
  (define-key global-map (kbd "C-c s") #'substitute-prefix-map))



;;; Something may try:
;; https://github.com/alezost/mwim.el  Move to the beginning/end of line, code or comment



;; To make it work,
;; you also need to add a shortcut to eval emacs-everywhere,
;; add a shortcut to eval this: emacsclient --eval "(emacs-everywhere)"
;; if you use raycast, you can create a Script Commands
(use-package emacs-everywhere
  :straight (emacs-everywhere
             :type git
             :host github
             :repo "tecosaur/emacs-everywhere"
             :fork t)
  :custom
  (emacs-everywhere-frame-parameters
   '((name . "emacs-everywhere") (fullscreen) (width . 105) (height . 25)))
  (emacs-everywhere-markdown-windows
   '(
     ;; Sites
     "Reddit" "Stack Exchange" "Stack Overflow" "Emacs China"
     ;; Web Apps
     "Discord" "Element" "Slack" "HedgeDoc" "HackMD" "Zulip"
     ;; Github
     "Pull Request" "Issue" "Comparing .*\\.\\.\\."
     ))
  ;; 適當增加等待時間，對待 focus 完成再 paste
  (emacs-everywhere-clipboard-sleep-delay 1)
  :config
  (defun spike-leung/emacs-everywhere-set-frame-position ()
    "Set the size and position of the emacs-everywhere frame."
    (set-frame-position (selected-frame) 550 550))
  (advice-add 'emacs-everywhere-set-frame-position :override #'spike-leung/emacs-everywhere-set-frame-position)

  (defun spike-leung/emacs-everywhere-setup-fill ()
    "Set `fill-column' to 72 and enable the fill-column indicator."
    (setq-local fill-column 72)
    (display-fill-column-indicator-mode 1))
  (add-hook 'emacs-everywhere-mode-hook #'spike-leung/emacs-everywhere-setup-fill)

  ;; Add this to your config to exclude tempf file from recent files
  (with-eval-after-load 'recentf
    (dolist (pattern emacs-everywhere-file-patterns)
      (add-to-list 'recentf-exclude pattern)))

  (defun spike-leung/emacs-everywhere-clean-temp-file-from-recentf ()
    (interactive)
    (setq recentf-list
          (seq-remove (lambda (f) (string-match-p "emacs-everywhere" f))
                      recentf-list))
    (recentf-save-list)))



;; docs: https://github.com/tbanel/uniline
(use-package uniline-transient
  :straight (uniline
             :type git
             :host github
             :repo "tbanel/uniline"
             :branch "main"))
(autoload 'uniline-mode "uniline-transient" nil t)



;;; others useful
;; - pangu-spacing: https://github.com/coldnew/pangu-spacing
;;   Minor-mode to add space between Chinese and English characters.



(provide 'init-editing)
;;; init-editing.el ends here
