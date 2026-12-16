;;; ffime-engine-wubi.el --- Wubi (character shape codes)  -*- lexical-binding: t; -*-

;; Wubi types a character or word as one to four letters.  The dictionary is
;; code -> candidates; the rank of a candidate in its code is its frequency.
;; Behaviour of the original table is kept: digits pick a candidate, SPC picks
;; the first, and a key that continues no code (top-up) first commits the
;; first candidate of the code typed so far and then starts the next code.

(require 'ffime-engine-conversion)

(defun ffime-wubi-make-composer (dictionary-file language &optional punctuation-file)
  "Return a Wubi composer on the TSV DICTIONARY-FILE.
PUNCTUATION-FILE, when given, maps the punctuation keys."
  (make-ffime-conversion-composer
   :parser #'ffime-conversion-parse-characters
   :converter (make-ffime-dictionary-converter
               :dictionary (ffime-dictionary-load-tsv-cached
                            dictionary-file :language language :separator ""))
   :punctuation (and punctuation-file
                     (ffime-dictionary-load-tsv-cached punctuation-file :separator ""))
   :key-chars "abcdefghijklmnopqrstuvwxyz"
   :separator ""
   :top-up t))

(provide 'ffime-engine-wubi)
;;; ffime-engine-wubi.el ends here
