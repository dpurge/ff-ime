;;; ffime-method-jpn-jpan.el --- Japanese, romaji to kana to kanji  -*- lexical-binding: t; -*-

;; Type romaji; the preedit shows hiragana.  SPC picks the first candidate,
;; digits pick by number, RET commits the hiragana.  F6, F7 and F8 commit what
;; was typed as plain hiragana, katakana or half-width katakana.  The dictionary is
;; dictionaries/jpn-jpan.tsv (yours: edit it, its rows win) plus, when present, the
;; generated dictionaries/jpn-jpan-jmdict.tsv (`task dictionary-jmdict'); both are
;; read again when a file changed and the method is activated.

(require 'ffime-core)
(require 'ffime-engine-kana)
(require 'ffime-engine-conjugation)

(defconst ffime-jpn--data-directory
  (expand-file-name "../dictionaries/"
                    (file-name-directory (or load-file-name buffer-file-name))))

(defun ffime-jpn--make-composer ()
  (let ((dictionary (ffime-dictionary-load-tsv-cached
                     (expand-file-name "jpn-jpan.tsv" ffime-jpn--data-directory)
                     :language 'jpn :separator ""
                     :fallback-files (list (expand-file-name "jpn-jpan-jmdict.tsv"
                                                             ffime-jpn--data-directory))
                     :expand #'ffime-conjugation-expand)))
    (make-ffime-conversion-composer
     :parser #'ffime-kana-parse
     :converter (make-ffime-kana-converter :dictionary dictionary)
     :key-chars "abcdefghijklmnopqrstuvwxyz'-,."
     :separator ""
     :finish-function #'ffime-kana-committed-text
     :script-function #'ffime-kana-script-text)))

(ffime-register-method
 (make-ffime-method
  :name "jpn-jpan"
  :title "jpn-jpan<"
  :description "Japanese: romaji to kana, kana to kanji with a TSV dictionary."
  :make-composer #'ffime-jpn--make-composer
  :keymap ffime-minimal-mode-map))

(provide 'ffime-method-jpn-jpan)
;;; ffime-method-jpn-jpan.el ends here
