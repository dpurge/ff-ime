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
;; A dictionary may be read from a main file and optional fallback files (the
;; main file wins on the same code and phrase).  Only code and phrase are required.  Metadata is "key=value;key=value" and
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
  (trie (ffime-trie-create))
  (max-units 0))    ; the most units any code has

(defun ffime-dictionary-units (dictionary code)
  "Split CODE into the units of DICTIONARY."
  (if (string-empty-p (ffime-dictionary-separator dictionary))
      (mapcar #'string code)
    (split-string code (ffime-dictionary-separator dictionary) t)))

(defun ffime-dictionary-code (dictionary units)
  "Join UNITS into a code string of DICTIONARY."
  (string-join units (ffime-dictionary-separator dictionary)))

(defun ffime-dictionary-add (dictionary entry &optional without-prefixes)
  "Add ENTRY to the indexes of DICTIONARY.
With WITHOUT-PREFIXES it is only found by its exact code, by
`ffime-dictionary-exact' and `ffime-dictionary-common-prefixes', not as a
completion of a longer input (`ffime-dictionary-prefix'): generated forms use
this, a trie node per character costs most of the time of a big dictionary."
  (let* ((code (ffime-entry-code entry))
         (index (ffime-dictionary-index dictionary))
         (units (and (not (and without-prefixes
                               (string-empty-p (ffime-dictionary-separator dictionary))))
                     (ffime-dictionary-units dictionary code))))
    (setf (ffime-dictionary-max-units dictionary)
          (max (ffime-dictionary-max-units dictionary)
               (if units (length units) (length code))))
    (puthash code (nconc (gethash code index) (list entry)) index)
    (unless without-prefixes
      (ffime-trie-insert (ffime-dictionary-trie dictionary) units entry))))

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
  "Return (N . ENTRIES) for each prefix of UNITS of length N that is a code.
Shortest prefix first; every entry counts, also those added without prefixes."
  (let ((index (ffime-dictionary-index dictionary))
        (separator (ffime-dictionary-separator dictionary))
        (code nil) (n 0) (result nil))
    (while (and units (< n (ffime-dictionary-max-units dictionary)))
      (setq code (if code (concat code separator (pop units)) (pop units)))
      (cl-incf n)
      (when-let* ((entries (gethash code index)))
        (push (cons n (ffime-dictionary--by-frequency entries)) result)))
    (nreverse result)))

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

(defun ffime-dictionary--read-tsv (dictionary file language skip-existing)
  "Add the rows of the TSV FILE to DICTIONARY.
With SKIP-EXISTING a row DICTIONARY already has (code and phrase) is left out."
  (let ((line-number 0))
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
            (unless (and skip-existing
                         (cl-find (nth 1 fields)
                                  (gethash (nth 0 fields) (ffime-dictionary-index dictionary))
                                  :key #'ffime-entry-phrase :test #'equal))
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
                :language language)))))))))

(cl-defun ffime-dictionary-load-tsv (file &key language (separator " ") expand fallback-files)
  "Read the TSV dictionary FILE and return an `ffime-dictionary'.
FALLBACK-FILES, a list, are read after FILE when they exist; a row of theirs
whose code and phrase FILE already has is left out, so FILE wins.
EXPAND, a function, is called on the finished dictionary (it may add entries)."
  (let ((dictionary (make-ffime-dictionary :language language
                                           :separator separator)))
    (ffime-dictionary--read-tsv dictionary file language nil)
    (dolist (fallback fallback-files)
      (when (file-readable-p fallback)
        (ffime-dictionary--read-tsv dictionary fallback language t)))
    (when expand (funcall expand dictionary))
    dictionary))

;;; Cache

(defvar ffime-dictionary--cache (make-hash-table :test #'equal)
  "FILE, language and separator -> (STAMP . DICTIONARY).")

(cl-defun ffime-dictionary-load-tsv-cached (file &key language (separator " ") expand
                                                 fallback-files)
  "Like `ffime-dictionary-load-tsv', but read again only when a file changed.
Big dictionaries take seconds to index, so methods use this one."
  (let* ((key (list (expand-file-name file) language separator expand fallback-files))
         (stamp (mapcar (lambda (name)
                          (let ((attributes (file-attributes name)))
                            (list (nth 5 attributes) (nth 7 attributes))))
                        (cons file fallback-files)))
         (hit (gethash key ffime-dictionary--cache)))
    (if (and hit (equal (car hit) stamp))
        (cdr hit)
      (let ((dictionary (ffime-dictionary-load-tsv file :language language
                                                   :separator separator
                                                   :expand expand
                                                   :fallback-files fallback-files)))
        (puthash key (cons stamp dictionary) ffime-dictionary--cache)
        dictionary))))

(provide 'ffime-dictionary)
;;; ffime-dictionary.el ends here
