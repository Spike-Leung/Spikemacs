;;; init-ui.el --- UI related setting -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:

(require 'solar)



(defun sanityinc/maybe-suspend-frame ()
  "Stop `C-z' from minimizing windows under OS X."
  (interactive)
  (unless (and *is-a-mac* window-system)
    (suspend-frame)))

(keymap-global-set "C-z" 'sanityinc/maybe-suspend-frame)



;; Window size and features

(when (fboundp 'tool-bar-mode)
  (tool-bar-mode -1))
(when (fboundp 'set-scroll-bar-mode)
  (set-scroll-bar-mode nil))

(menu-bar-mode -1)

;; hide titlebar
;; see: https://github.com/d12frosted/homebrew-emacs-plus#emacs-29-1
(add-to-list 'default-frame-alist '(undecorated-round . t))



;; text related

;; Change global font size easily
(use-package default-text-scale
  :init
  (default-text-scale-mode))

;; About Aporetic: https://github.com/protesilaos/aporetic
(set-face-attribute 'default nil :height 220 :font "Aporetic Serif Mono")
(dolist (fontset '(han kana hangul cjk-misc))
  (set-fontset-font "fontset-default" fontset
                    (font-spec :family "I.Ming")))



;; you can insert page-break-lines with "C-q C-l"
(use-package page-break-lines
  :diminish
  :defer nil
  :hook ((after-init . global-page-break-lines-mode)
         ;; browse-kill-ring use "^L" (page-break-lines) also
         (browse-kill-ring-mode . page-break-lines-mode)))



;; theme
(use-package modus-themes
  :straight (modus-themes :host github :repo "protesilaos/modus-themes" :branch "main")
  :config
  (setq modus-themes-italic-constructs t
        modus-themes-bold-constructs t
        modus-themes-disable-other-themes t)
  (setq modus-themes-common-palette-overrides
        '((bg-prose-block-contents unspecified))))

(use-package ef-themes
  :straight (ef-themes :host github :repo "protesilaos/ef-themes" :branch "main"))

(use-package doric-themes
  :straight (doric-themes :host github :repo "protesilaos/doric-themes" :branch "main")
  :config
  ;; remove unlike doric dark themes
  (setq doric-themes-dark-themes
        (seq-difference doric-themes-dark-themes '(doric-pine doric-walnut))))

(use-package au-themes
  :straight (au-themes :host github :repo "szymonwilczek/au-themes" :branch "main"))

(defun spike-leung/get-day-phase-by-time ()
  "Return day, dawn, night by locale time."
  (let* ((calendar-longitude 114.158283) ;; Hong Kong
         (calendar-latitude 22.281833)
         (calendar-time-zone 480)
         (l (solar-sunrise-sunset (calendar-current-date)))
         (hour (lambda (x) (and x (if (consp x) (car x) x))))
         (sunrise-hour (funcall hour (car l)))
         (sunset-hour (funcall hour (cadr l)))
         (dusk-hour (- sunset-hour 1))
         (dawn-hour (- sunrise-hour 1))
         (t0 (decode-time nil "Asia/Hong_Kong"))
         (now-hour (+ (nth 2 t0) (/ (nth 1 t0) 60.0))))
    (cond
     ((and (>= now-hour dawn-hour) (< now-hour sunrise-hour)) 'dawn)
     ((and (>= now-hour sunrise-hour) (< now-hour dusk-hour)) 'day)
     ((and (>= now-hour dusk-hour) (< now-hour sunset-hour)) 'dusk)
     (t 'night))))

(defun spike-leung/load-theme-by-time (light-fn dark-fn)
  "Call LIGHT-FN between sunrise and sunset, otherwise DARK-FN."
  (let ((time-phase (spike-leung/get-day-phase-by-time)))
    (if (eq 'night time-phase)
        (funcall dark-fn)
      (funcall light-fn))))

(defun spike-leung/themes-load-random--variant (variant family)
  "Random load theme with VARIANT and FAMILY.
VARIANT should be light or dark,
FAMILY should be one of modus, ef, doric, au."
  (let ((modus-themes-include-derivatives-mode t))
    (cond
     ((eq 'au family) (au-themes-load-random variant))
     ((eq 'ef family) (let ((ef-themes-take-over-modus-themes-mode t))
                        (modus-themes-load-random variant)))
     ((eq 'doric family) (let ((doric-themes-take-over-modus-themes-mode t))
                           (modus-themes-load-random variant)))
     ((eq 'modus family) (modus-themes-load-random variant)))))

(defun spike-leung/themes-load-random (&optional variant)
  "Random load themes.

Rotate from `modus-themes', `ef-themes', `doric-themes', `au-themes'.
Use light themes at day, use dark themes at night.

If pass VARIANT as argument, random by VARIANT, may be light or dark."
  (interactive)
  (require 'modus-themes)
  (require 'ef-themes)
  (require 'doric-themes)
  (require 'au-themes)
  (let ((time-phase (spike-leung/get-day-phase-by-time))
        (family (seq-random-elt
                 (flatten-list
                  (seq-mapcat
                   (lambda (spec) (make-list (car spec) (cdr spec)))
                   '((2 modus) (2 au) (4 doric) (4 ef)))))))
    (if variant
        (spike-leung/themes-load-random--variant variant family)
      (cond
       ((eq 'day time-phase) (spike-leung/themes-load-random--variant 'light family))
       ;; au-themes 對比度比較低
       ;; 黎明和黃昏天色較暗，亮色主題會顯得太亮，暗色主題又太暗，au-themes 就剛好
       ((or (eq 'dawn time-phase) (eq 'dusk time-phase)) (au-themes-load-random-light))
       ((eq 'night time-phase) (spike-leung/themes-load-random--variant 'dark family))))
    (if (eq 'night time-phase)
        (setq spike-leung/current-theme-variant 'dark)
      (setq spike-leung/current-theme-variant 'light))))

(defvar spike-leung/current-theme-variant 'light
  "Current theme's variant value，can be light or dark, default to light.")

(defun light()
  "Load random light themes."
  (interactive)
  (setq spike-leung/current-theme-variant 'light)
  (spike-leung/themes-load-random 'light)
  (modify-frame-parameters nil `((alpha . 100))))

(defun dark()
  "Load random dark themes."
  (interactive)
  (setq spike-leung/current-theme-variant 'dark)
  (spike-leung/themes-load-random 'dark)
  ;; 暗色主题适当降低透明度，看起来更好看。不同的主题适合不同的透明度。
  (let ((theme (format "%s" custom-enabled-themes)))
    (cond
     ((string-match-p "modus-" theme)
      (modify-frame-parameters nil `((alpha . 80))))
     ((string-match-p "ef-" theme)
      (modify-frame-parameters nil `((alpha . 92))))
     ((or (string-match-p "doric-" theme) (string-match-p "au-" theme))
      (modify-frame-parameters nil `((alpha . 95)))))))

;; 要在 desktop 加载后再执行，避免被 desktop 记录的主题覆盖，导致混乱
(add-hook 'desktop-after-read-hook #'spike-leung/themes-load-random)
(keymap-global-set "<f6>" #'spike-leung/themes-load-random)

(defun spike-leung/save-org-html-htmlize-generate-css (&rest _)
  "Save content generated by `org-html-htmlize-generate-css' to files."
  (with-current-buffer "*html*"
    (cond
     ((eq spike-leung/current-theme-variant 'light)
      (write-region nil nil "~/git/taxodium/scripts/light.txt" nil))
     ((eq spike-leung/current-theme-variant 'dark)
      (write-region nil nil "~/git/taxodium/scripts/dark.txt" nil))))
  (kill-buffer "*html*"))

(advice-remove 'org-html-htmlize-generate-css #'spike-leung/save-org-html-htmlize-generate-css)
(advice-add 'org-html-htmlize-generate-css :after #'spike-leung/save-org-html-htmlize-generate-css)



;;; icons
(use-package nerd-icons :defer nil)



(use-package hl-line
  :hook ((ibuffer-mode . hl-line-mode)
         (dired-mode . hl-line-mode)
         (org-agenda-mode . hl-line-mode)))



;; opacity

(defun sanityinc/adjust-opacity (frame incr)
  "Adjust the background opacity of FRAME by increment INCR."
  (unless (display-graphic-p frame)
    (error "Cannot adjust opacity of this frame"))
  (let* ((oldalpha (or (frame-parameter frame 'alpha) 100))
         ;; The 'alpha frame param became a pair at some point in
         ;; emacs 24.x, e.g. (100 100)
         (oldalpha (if (listp oldalpha) (car oldalpha) oldalpha))
         (newalpha (+ incr oldalpha)))
    (when (and (<= frame-alpha-lower-limit newalpha) (>= 100 newalpha))
      (modify-frame-parameters frame (list (cons 'alpha newalpha))))))

(keymap-global-set "C-M-8" (lambda () (interactive) (sanityinc/adjust-opacity nil -2)))
(keymap-global-set "C-M-9" (lambda () (interactive) (sanityinc/adjust-opacity nil 2)))
(keymap-global-set "C-M-7" (lambda () (interactive) (modify-frame-parameters nil `((alpha . 100)))))



;; Visually highlight the selected buffer.

(use-package dimmer
  :diminish
  :custom
  (dimmer-adjustment-mode :desaturate)
  (dimmer-fraction 0.25)
  :hook (after-init . dimmer-mode))



(use-package spacious-padding
  :defer nil
  :config
  (spacious-padding-mode 1))



(when (fboundp 'pixel-scroll-precision-mode)
  (pixel-scroll-precision-mode))



;; Set some mode to fullfrmae

(defun sanityinc/display-buffer-full-frame (buffer alist)
  "If it's not visible, display buffer full-frame, saving the prior window config.
The saved config will be restored when the window is quit later.
BUFFER and ALIST are as for `display-buffer-full-frame'."
  (let ((initial-window-configuration (current-window-configuration)))
    (or (display-buffer-reuse-window buffer alist)
        (let ((full-window (display-buffer-full-frame buffer alist)))
          (prog1
              full-window
            (set-window-parameter full-window 'sanityinc/previous-config initial-window-configuration))))))

(defun sanityinc/maybe-restore-window-configuration (orig &optional kill window)
  (let* ((window  (or window (selected-window)))
         (to-restore (window-parameter window 'sanityinc/previous-config)))
    (set-window-parameter window 'sanityinc/previous-config nil)
    (funcall orig kill window)
    (when to-restore
      (set-window-configuration to-restore))))

(advice-add 'quit-window :around 'sanityinc/maybe-restore-window-configuration)

(defmacro sanityinc/fullframe-mode (mode)
  "Configure buffers that open in MODE to display in full-frame."
  `(add-to-list 'display-buffer-alist
                (cons (cons 'major-mode ,mode)
                      (list 'sanityinc/display-buffer-full-frame))))

(dolist (mode '(package-menu-mode magit-status-mode ibuffer-mode))
  (sanityinc/fullframe-mode mode))



(use-package pulsar
  :bind
  ( :map global-map
    ("C-x l" . pulsar-pulse-line)
    ("C-x L" . pulsar-highlight-temporarily))
  :init
  (pulsar-global-mode 1)
  :config
  (setq pulsar-delay 0.05)
  (setq pulsar-iterations 10)
  (let ((pulsar-pulse-functions-list '(pop-to-mark-command
                                       winum-select-window-1
                                       winum-select-window-2
                                       winum-select-window-3
                                       winum-select-window-4
                                       winum-select-window-5
                                       winum-select-window-6
                                       winum-select-window-7
                                       winum-select-window-8
                                       winum-select-window-9
                                       winum-select-window-0-or-10
                                       flymake-goto-prev-error
                                       flymake-goto-next-error)))
    (dolist (f pulsar-pulse-functions-list)
      (add-to-list 'pulsar-pulse-functions f)))
  (add-hook 'next-error-hook #'pulsar-pulse-line))


;;; mode-line

;; Display the current command and its key or mouse binding
(use-package keycast)

(use-package which-fun
  :straight nil
  :init
  (setq which-func-display 'mode)
  :hook ((after-init . which-function-mode)))



(provide 'init-ui)
;;; init-ui.el ends here
