;;; acsl-ts-mode.el --- Major mode for ACSL  -*- lexical-binding:t -*-

;; Copyright (C) 2026 Lucas Ransan

;; Author: Lucas Ransan <lucas@ransan.fr>
;; Version: 0.0.1
;; Keywords: acsl, languages, tree-sitter

;; This file is not part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; This package provides a major mode to edit ACSL annotated C files,
;; powered by tree-sitter.

;;; Code:

(require 'treesit)
(require 'c-ts-mode)

(defun acsl-ts-magic-match-p ()
  "Return non-nil if the current buffer looks like ACSL annotated
C code."
  ;; Logic taken from set-auto-mode--apply-alist.
  (if buffer-file-name
      (let ((name buffer-file-name)
            (remote-id (file-remote-p buffer-file-name)))
        ;; Remove backup-suffixes from the file name.
        (setq name (file-name-sans-versions name))
        ;; Remove remote file name identification.
        (when (and (stringp remote-id)
                   (string-match (regexp-quote remote-id) name))
          (setq name (substring name (match-end 0))))
        ;; Match for /*@ or //@ in a C file.
        (and (string-match "\\.[ch]\\'" name)
             (re-search-forward "/[/*]@" nil t)))))

(defconst acsl-ts-font-lock-settings
  (treesit-font-lock-rules
   :default-language 'acsl
   :feature 'base
   :override t
   '((acsl_annotation) @default)))

(defconst acsl-ts-range-rules
  `(,@(treesit-range-rules
       :embed 'acsl
       :host 'c
       :local t
       :offset '(2 . -2)
       `(((comment) @cap
          (:match "/\\*@" @cap))))

    ,@(treesit-range-rules
       :embed 'acsl
       :host 'c
       :local t
       :offset '(2 . 0)
       `(((comment) @cap
          (:match "//@" @cap))))))

;;;###autoload
(define-derived-mode acsl-ts-mode c-ts-mode
  "ACSL"
  "Major mode for editing ACSL annotated C, powered by tree-sitter."

  (setq-local ;;treesit-primary-parser primary-parser
              treesit-font-lock-settings (append treesit-font-lock-settings
                                                 acsl-ts-font-lock-settings)
              treesit-range-settings (append treesit-range-settings
                                             acsl-ts-range-rules)))

;;;###autoload
(add-to-list 'magic-mode-alist
             '(acsl-ts-magic-match-p . acsl-ts-mode))

(provide 'acsl-ts-mode)
;;; acsl-ts-mode.el ends here
