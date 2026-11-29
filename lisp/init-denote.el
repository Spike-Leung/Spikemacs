;;; init-denote.el --- Denote Related -*- lexical-binding: t -*-
;;; Commentary:
;;; Code:



(defconst spike-leung/denote-directory--note "~/notes"
  "Variable `denote-directory' for note.")

(defconst spike-leung/denote-directory--taxodium "~/git/taxodium/posts"
  "Variable `denote-directory' for taxodium(my blog).")



(use-package denote
  :straight (denote
             :type git
             :host github
             :repo "protesilaos/denote"
             :branch "main")
  :after (org)
  :hook (dired-mode . denote-dired-mode) ; Apply colours to Denote names in Dired.
  :bind (("C-c n n" . spike-leung/denote-open-or-create--note)
	 ("C-c n t" . spike-leung/denote-open-or-create--taxodium)
	 ("C-c n N" . denote-silo-open-or-create)
	 ("C-c n i" . denote-link-or-create)
	 ("C-c n I" . denote-add-links)
	 ("C-c n b" . denote-backlinks)
	 ("C-c n g" . denote-grep)
	 ("C-c n r" . denote-rename-file)
	 ("C-c n R" . denote-rename-file-using-front-matter)
         ("C-c n d" . denote-rename-file-date)
	 :map dired-mode-map
	 ("C-c C-d C-i" . denote-dired-link-marked-notes)
	 ("C-c C-d C-r" . denote-dired-rename-files)
	 ("C-c C-d C-k" . denote-dired-rename-marked-files-with-keywords)
	 ("C-c C-d C-R" . denote-dired-rename-marked-files-using-front-matter)
	 ("C-c C-d C-f" . spike-leung/denote-dired-mode))
  :custom
  (denote-link-description-format #'spike-leung/denote-link-description-with-signature-and-title-and-subtitle)
  (denote-excluded-files-regexp "hidden")
  (denote-excluded-directories-regexp "journal")
  (denote-org-store-link-to-heading t)
  :config
  (setq denote-directory (expand-file-name spike-leung/denote-directory--note)
        denote-silo-directories (list
                                 spike-leung/denote-directory--note
                                 spike-leung/denote-directory--taxodium)
        denote-infer-keywords t
        denote-sort-keywords t
        denote-prompts '(title keywords)
        denote-date-prompt-use-org-read-date t
        ;; see: https://protesilaos.com/emacs/denote#h:fed09992-7c43-4237-b48f-f654bc29d1d8
        org-export-allow-bind-keywords t)

  ;; automatically rename denote buffers using the `denote-rename-buffer-format'.
  (denote-rename-buffer-mode 1)

  (defun spike-leung/denote-dired-mode ()
    "replace `diredfl-mode' with `denote-dired-mode'."
    (interactive)
    (diredfl-mode -1)
    (denote-dired-mode 1))

  (defun spike-leung/denote-open-or-create--note ()
    "use `denote-silo-open-or-create' to open note dir."
    (interactive)
    (denote-silo-open-or-create spike-leung/denote-directory--note))

  (defun spike-leung/denote-open-or-create--taxodium ()
    "use `denote-silo-open-or-create' to open blog dir."
    (interactive)
    (denote-silo-open-or-create spike-leung/denote-directory--taxodium))

  (defun spike-leung/denote-link-description-with-signature-and-title-and-subtitle (file &optional file-type)
    "Return link description for FILE with FILE-TYPE.
For backward compatibility, FILE-TYPE is an optional parameter.  If it
is nil, then compute FILE-TYPE internally.

- If the region is active, use it as the description.

- If FILE has a signature, then format the description as a sequence of
  the signature text and the title with two spaces between them.

- If FILE does not have a signature, then use its title as the
  description.

- If FILE has subtitle, append subtitle

- If none of the above works, return an empty string.

This function is useful as the value of the user option
`denote-link-description-format' (which can optionally be bound to a
function)."
    (let* ((type (or file-type (denote-filetype-heuristics file)))
           (signature (denote-retrieve-filename-signature file))
           (title (denote-retrieve-title-or-filename file type))
           (region-text (denote--get-active-region-content))
           (subtitle (spike-leung/denote--get-subtitle file)))
      (cond
       (region-text region-text)
       ((and signature title) (format "%s  %s" signature title))
       ((and title subtitle) (format "%s - %s" title subtitle))
       (title (format "%s" title))
       (signature (format "%s" signature))
       (t ""))))
  )

(use-package denote-silo)
(use-package denote-org
  :commands
  (denote-org-dblock-insert-links))



(use-package denote-journal
  :commands (denote-journal-new-entry
             denote-journal-new-or-existing-entry
             denote-journal-link-or-create-entry)
  :bind (("C-c n j" . denote-journal-new-or-existing-entry))
  :hook (calendar-mode . denote-journal-calendar-mode)
  :config
  (setq
   denote-journal-directory "~/notes/journal"
   denote-journal-title-format "%Y-%m-%d %a %X"))



(defconst spike-leung/denote--header-limit 8000
  "Number of bytes read from a file header when looking for keywords.")

(defvar spike-leung/denote--path-cache nil
  "Publish-time cache used by `spike-leung/denote--path-cache-get'.
Value is a hash table of `denote-directories' results to identifier
tables.  When nil, lookups go through `denote-get-path-by-id'.")

(defvar spike-leung/denote--export-file-name-cache nil
  "Publish-time cache for `spike-leung/denote--get-export-file-name'.
Value is a hash table of file names to keyword values.")

(defun spike-leung/denote--read-keyword (file keyword)
  "Return the value of KEYWORD in FILE, or nil if not found.
KEYWORD is the keyword name without the `#+' prefix.  Only the
beginning of FILE is read, with a fallback to the whole file when
the keyword may be past the truncation point."
  (let ((regexp (format "^#\\+%s:[ \t]*\\(.*\\)$" (regexp-quote keyword)))
        (limit spike-leung/denote--header-limit)
        (size (file-attribute-size (file-attributes file))))
    (with-temp-buffer
      (insert-file-contents file nil 0 (min size limit))
      (goto-char (point-min))
      (cond
       ((re-search-forward regexp nil t)
        (string-trim (match-string-no-properties 1)))
       ((<= size limit) nil)
       (t
        (erase-buffer)
        (insert-file-contents file)
        (goto-char (point-min))
        (when (re-search-forward regexp nil t)
          (string-trim (match-string-no-properties 1))))))))

(defun spike-leung/denote--get-export-file-name (file)
  "Find #+export_file_name in FILE and return its value.
Return nil if not found or FILE does not exist.  Cached per file
when `spike-leung/denote--export-file-name-cache' is non-nil."
  (when (and file (file-exists-p file))
    (if (not spike-leung/denote--export-file-name-cache)
        (spike-leung/denote--read-keyword file "export_file_name")
      (let ((cached (gethash file spike-leung/denote--export-file-name-cache 'cache-miss)))
        (if (not (eq cached 'cache-miss))
            cached
          (puthash file
                   (spike-leung/denote--read-keyword file "export_file_name")
                   spike-leung/denote--export-file-name-cache))))))

(defun spike-leung/denote--get-subtitle (file)
  "Find #+subtitle in FILE and return its value.
Return nil if not found or FILE does not exist."
  (when (and file (file-exists-p file))
    (spike-leung/denote--read-keyword file "subtitle")))

(defun spike-leung/denote--build-path-table ()
  "Return hash table mapping denote identifier to a list of files.
Built from `denote-directory-files' with the current silo."
  ;; 用 `equal'，衹要結構和內容相同即相等
  (let ((table (make-hash-table :test #'equal)))
    (dolist (file (denote-directory-files nil nil nil nil :has-identifier))
      ;; 可能在在 identifier 相同的文件，這裡 gethash 先讀取現有的，然後合併
      (push file (gethash (denote-retrieve-filename-identifier file) table)))
    table))

(defun spike-leung/denote--path-cache-get (id)
  "Return absolute path of denote ID string, using the publish cache."
  (if (not spike-leung/denote--path-cache)
      (denote-get-path-by-id id)
    (let* ((dirs (denote-directories))
           (table (or (gethash dirs spike-leung/denote--path-cache)
                      (puthash dirs
                               (spike-leung/denote--build-path-table)
                               spike-leung/denote--path-cache)))
           (files (gethash id table)))
      (cond
       ((null files) nil)
       ;; 衹有一個文件
       ((null (cdr files)) (car files))
       ;; 多個文件按最權威的取
       (t (denote--get-path-by-id-pick-likely-authoritative-file files))))))

;;; make denote-link-ol-export support #+export_file_name
;; see also: https://jiewawa.me/2024/03/blogging-with-denote-and-hugo/
(defun spike-leung/denote-link-ol-export (link description format &optional info)
  "Export a `denote:' link from Org files.
The LINK, DESCRIPTION, and FORMAT are handled by the export backend.
INFO is the export communication channel plist."
  (pcase-let* ((`(,path ,query ,file-search) (denote-link--ol-resolve-link-to-target link :full-data))
	       (export-file-name (when path (spike-leung/denote--get-export-file-name path)))
	       (anchor (if export-file-name
			   export-file-name
			 (when path (file-relative-name (file-name-sans-extension path)))))
	       (desc (cond
		      (description)
		      (file-search (format "denote:%s::%s" query file-search))
		      (t (concat "denote:" query))))
               (ext org-html-extension)
               (base-url (plist-get info :base-url)))
    (if path
        (pcase format
	  ('html (if file-search
		     (format "<a href=\"%s.%s%s\">%s</a>" (url-encode-url anchor) ext file-search desc)
		   (format "<a href=\"%s.%s\">%s</a>" (url-encode-url anchor) ext desc)))
	  ('latex (format "\\href{%s}{%s}" (replace-regexp-in-string "[\\{}$%&_#~^]" "\\\\\\&" path) desc))
	  ('texinfo (format "@uref{%s,%s}" path desc))
	  ('ascii (if base-url
		      (format "[%s] <%s%s.%s%s>" desc base-url
			      (url-encode-url anchor) ext (or file-search ""))
		    (format "[%s] <denote:%s>" desc link)))
	  ('md (format "[%s](%s)" desc path))
	  (_ path))
      (format-message "[[Denote query for `%s']]" query))))


(defun spike-leung/denote-link-ol-export--register (_backend)
  "Register `denote:' link export function for the current backend."
  (org-link-set-parameters "denote" :export #'spike-leung/denote-link-ol-export))

(add-hook 'org-export-before-processing-hook
          #'spike-leung/denote-link-ol-export--register)



(provide 'init-denote)
;;; init-denote.el ends here
