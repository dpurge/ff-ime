;;; ffime-dictionary.el --- Entries, TSV loading, lookup  -*- lexical-binding: t; -*-

;; A dictionary maps a code to entries.  The code is a string of units joined
;; by the dictionary's separator: "ni hao" for pinyin (separator " "),
;; "nihongo" for kana (separator "", one unit per character).  The dictionary
;; does not know what the units mean; the converter that uses it does.
;;
;; Two indexes are kept: a hash table for exact codes and a trie for prefixes.
;;
;; TSV file format (UTF-8, one entry per line, '#' starts a comment):
;;   code <TAB> phrase <TAB> transcription <TAB> frequency <TAB> annotation
;;        <TAB> metadata
;; Only code and phrase are required.  Metadata is "key=value;key=value" and
;; becomes a plist (:key "value" ...), e.g. gardiner=A1 or sign-name=AN.

(require 'cl-lib)
(require 'subr-x)
(require 'ffime-trie)

(cl-defstruct ffime-entry
  code phrase transcription language frequency part-of-speech annotation metadata)

(cl-defstruct ffime-dictionary
  language
  (separator " ")   ; "" means one unit per character
  (index (make-hash-table :test #'equal))
  (trie (ffime-trie-create)))

(defun ffime-dictionary-units (dictionary code)
  "Split CODE into the units of DICTIONARY."
  (if (string-empty-p (ffime-dictionary-separator dictionary))
      (mapcar #'string code)
    (split-string code (ffime-dictionary-separator dictionary) t)))

(defun ffime-dictionary-code (dictionary units)
  "Join UNITS into a code string of DICTIONARY."
  (string-join units (ffime-dictionary-separator dictionary)))

(defun ffime-dictionary-add (dictionary entry)
  "Add ENTRY to both indexes of DICTIONARY."
  (let ((code (ffime-entry-code entry))
        (index (ffime-dictionary-index dictionary)))
    (puthash code (nconc (gethash code index) (list entry)) index)
    (ffime-trie-insert (ffime-dictionary-trie dictionary)
                       (ffime-dictionary-units dictionary code) entry)))

(defun ffime-dictionary--by-frequency (entries)
  "Return ENTRIES, most frequent first.
Equal frequencies are ordered by code, numbers in natural order (A2 before
A10), so the order never depends on hash table order."
  (sort (copy-sequence entries)
        (lambda (a b)
          (let ((frequency-a (or (ffime-entry-frequency a) 0))
                (frequency-b (or (ffime-entry-frequency b) 0)))
            (if (= frequency-a frequency-b)
                (string-version-lessp (ffime-entry-code a) (ffime-entry-code b))
              (> frequency-a frequency-b))))))

(defun ffime-dictionary-exact (dictionary units)
  "Return entries whose code is exactly UNITS, most frequent first."
  (ffime-dictionary--by-frequency
   (gethash (ffime-dictionary-code dictionary units)
            (ffime-dictionary-index dictionary))))

(defun ffime-dictionary-prefix (dictionary units &optional limit)
  "Return entries whose code starts with UNITS, most frequent first.
LIMIT caps how many entries are collected before sorting."
  (ffime-dictionary--by-frequency
   (ffime-trie-prefix (ffime-dictionary-trie dictionary) units limit)))

(defun ffime-dictionary-common-prefixes (dictionary units)
  "Return (N . ENTRIES) for each prefix of UNITS of length N that is a code."
  (mapcar (lambda (hit)
            (cons (car hit) (ffime-dictionary--by-frequency (cdr hit))))
          (ffime-trie-common-prefixes (ffime-dictionary-trie dictionary) units)))

(defun ffime-dictionary--field (fields n)
  "Return field N of FIELDS, or nil when missing or empty."
  (let ((field (nth n fields)))
    (and field (not (string-empty-p field)) field)))

(defun ffime-dictionary--metadata (field)
  "Parse FIELD, \"key=value;key=value\", into a plist; nil for an empty FIELD."
  (when field
    (cl-loop for pair in (split-string field ";" t "[ \t]+")
             for parts = (split-string pair "=")
             append (list (intern (concat ":" (string-trim (car parts))))
                          (string-trim (string-join (cdr parts) "="))))))

(cl-defun ffime-dictionary-load-tsv (file &key language (separator " ") expand)
  "Read the TSV dictionary FILE and return an `ffime-dictionary'.
EXPAND, a function, is called on the finished dictionary (it may add entries)."
  (let ((dictionary (make-ffime-dictionary :language language
                                           :separator separator))
        (line-number 0))
    (with-temp-buffer
      (let ((coding-system-for-read 'utf-8))
        (insert-file-contents file))
      (dolist (line (split-string (buffer-string) "\n"))
        (cl-incf line-number)
        (unless (or (string-empty-p (string-trim line))
                    (string-prefix-p "#" line))
          (let ((fields (split-string line "\t")))
            (unless (and (ffime-dictionary--field fields 0)
                         (ffime-dictionary--field fields 1))
              (error "%s:%d: a line needs a code and a phrase separated by a tab: %S"
                     file line-number line))
            (ffime-dictionary-add
             dictionary
             (make-ffime-entry
              :code (nth 0 fields)
              :phrase (nth 1 fields)
              :transcription (ffime-dictionary--field fields 2)
              :frequency (string-to-number (or (ffime-dictionary--field fields 3) "0"))
              :annotation (ffime-dictionary--field fields 4)
              :metadata (ffime-dictionary--metadata
                         (ffime-dictionary--field fields 5))
              :language language))))))
    (when expand (funcall expand dictionary))
    dictionary))

;;; Cache

(defvar ffime-dictionary--cache (make-hash-table :test #'equal)
  "FILE, language and separator -> (STAMP . DICTIONARY).")

(cl-defun ffime-dictionary-load-tsv-cached (file &key language (separator " ") expand)
  "Like `ffime-dictionary-load-tsv', but read FILE again only when it changed.
Big dictionaries take seconds to index, so methods use this one."
  (let* ((key (list (expand-file-name file) language separator expand))
         (attributes (file-attributes file))
         (stamp (list (nth 5 attributes) (nth 7 attributes)))
         (hit (gethash key ffime-dictionary--cache)))
    (if (and hit (equal (car hit) stamp))
        (cdr hit)
      (let ((dictionary (ffime-dictionary-load-tsv file :language language
                                                   :separator separator
                                                   :expand expand)))
        (puthash key (cons stamp dictionary) ffime-dictionary--cache)
        dictionary))))

(provide 'ffime-dictionary)
;;; ffime-dictionary.el ends here
