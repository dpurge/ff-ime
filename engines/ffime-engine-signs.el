;;; ffime-engine-signs.el --- Sign dictionaries (cuneiform, hieroglyphs)  -*- lexical-binding: t; -*-

;; A sign method types a code (a sign name or reading, a Gardiner number) and
;; picks a sign from a dictionary.  One code may have several candidates, and
;; a phrase may be any string: one sign or a sequence of signs.  Entries carry
;; an annotation (sign name) and metadata (plist), shown or kept on the
;; candidate.
;;
;; The parser only cuts the keys into characters (case folded); the dictionary
;; uses the empty separator, so the trie gives prefix completion: typing "a"
;; also offers "a2", "ab", ... after the exact matches.  Digits are part of
;; codes, so candidates are picked with Shift+1 .. Shift+9 (`select-keys');
;; SPC picks the first.

(require 'cl-lib)
(require 'ffime-converter)
(require 'ffime-engine-conversion)

(defconst ffime-signs--key-chars
  (concat "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
  "Characters of sign codes.")

(defalias 'ffime-signs-parse #'ffime-conversion-parse-characters
  "Parse the code typed so far: one slot per character, lower case.")

(defun ffime-signs-make-composer (dictionary-file language)
  "Return a composer on the TSV DICTIONARY-FILE; its codes are lower case."
  (make-ffime-conversion-composer
   :parser #'ffime-signs-parse
   :converter (make-ffime-dictionary-converter
               :dictionary (ffime-dictionary-load-tsv-cached
                            dictionary-file :language language :separator ""))
   :key-chars ffime-signs--key-chars
   :separator ""
   :page-size 9
   :select-keys "!@#$%^&*("
   :show-labels t))

(provide 'ffime-engine-signs)
;;; ffime-engine-signs.el ends here
