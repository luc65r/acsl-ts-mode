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

(defun acsl-ts-range-query (beg end)
  (let* ((query '(((comment) @cap ; TODO: compile query
                   (:match "^/[*/]@" @cap))))
         (parser (treesit-parser-create 'acsl))
         (cap-ranges (treesit-query-range 'c query beg end))
         (ranges (mapcar (pcase-lambda (`(,a . ,b))
                           (if (eq (char-after (1+ a)) ?*)
                               `(,(+ a 2) . ,(- b 2))
                             `(,(+ a 2) . ,b)))
                         cap-ranges)))
    (dolist (parser (treesit-parser-list))
      (when (eq (treesit-parser-language parser) 'acsl)
        (treesit-parser-set-included-ranges
         parser (or ranges
                    `((,(point-min) . ,(point-min)))))))))

(defconst acsl-ts-preproc-keywords
  '("#if" "#ifdef" "#ifndef"
    "#else" "#elif" "#elifdef" "#elifndef"
    "#endif" "#include"))

(defconst acsl-ts-keywords
  '("_Atomic" "break" "case" "const" "continue"
    "default" "do" "else" "enum"
    "extern" "for" "goto" "if" "inline"
    "register" "restrict" "return"
    "sizeof" "static" "struct"
    "switch" "typedef" "union"
    "volatile" "while"
    "requires" "check" "admit"
    "\\ghost" "\\let" "\\forall" "\\exists"))

(defvar acsl-ts-type-keywords
  '("long" "short" "signed" "unsigned"))

(defvar acsl-ts-operators
  '("=" "-" "*" "/" "+" "%" "~" "|" "&" "^" "<<" ">>" "->"
    "." "<" "<=" ">=" ">" "==" "!=" "!" "&&" "||" "-="
    "+=" "*=" "/=" "%=" "|=" "&=" "^=" ">>=" "<<=" "--" "++"))

(defconst acsl-ts-font-lock-settings
  (treesit-font-lock-rules
   ;; `:default-language' is not available in GNU Emacs 29.
   :language 'acsl
   :feature 'base
   :override t
   '((acsl_annotation) @default)

   :language 'acsl
   :feature 'comment
   :override t
   '((comment) @font-lock-comment-face)

   :language 'acsl
   :feature 'preprocessor
   :override t
   `((preproc_directive) @font-lock-preprocessor-face
     (preproc_ifdef
      name: (identifier) @font-lock-variable-name-face)
     (preproc_defined) @font-lock-preprocessor-face
     (preproc_defined (identifier) @font-lock-variable-name-face)
     [,@acsl-ts-preproc-keywords] @font-lock-preprocessor-face)

   :language 'acsl
   :feature 'keyword
   :override t
   `([,@acsl-ts-keywords] @font-lock-keyword-face)

   :language 'acsl
   :feature 'operator
   :override t
   `([,@acsl-ts-operators] @font-lock-operator-face
     "!" @font-lock-negation-char-face)

   :language 'acsl
   :feature 'literal
   :override t
   '((number_literal) @font-lock-number-face
     (char_literal) @font-lock-constant-face)

   :language 'acsl
   :feature 'type
   :override t
   `((primitive_type) @font-lock-type-face
     (type_identifier) @font-lock-type-face
     (sized_type_specifier) @font-lock-type-face
     [,@acsl-ts-type-keywords] @font-lock-type-face)

   :language 'acsl
   :feature 'label
   :override t
   '((labeled_statement
      label: (statement_identifier) @font-lock-constant-face))

   :language 'acsl
   :feature 'escape-sequence
   :override t
   '((escape_sequence) @font-lock-escape-face)

   :language 'acsl
   :feature 'property
   :override t
   '((field_identifier) @font-lock-property-use-face)

   :language 'acsl
   :feature 'bracket
   :override t
   '((["(" ")" "[" "]" "{" "}"]) @font-lock-bracket-face)

   :language 'acsl
   :feature 'delimiter
   :override t
   '((["," ":" ";"]) @font-lock-delimiter-face)))

(defconst acsl-ts-range-rules
  ;; Use a query function here, because `:offset' does not exist in
  ;; GNU Emacs 29, and is broken in versions 30.1 and 30.2.
  (treesit-range-rules 'acsl-ts-range-query))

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
