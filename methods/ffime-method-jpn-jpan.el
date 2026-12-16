;;; ffime-method-jpn-jpan.el --- Japanese, romaji to kana to kanji  -*- lexical-binding: t; -*-

;; Type romaji; the preedit shows hiragana.  SPC picks the first candidate,
;; digits pick by number, RET commits the hiragana.  The dictionary is
;; dictionaries/jpn-jpan.tsv, read every time the method is activated.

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
                     :expand #'ffime-conjugation-expand)))
    (make-ffime-conversion-composer
     :parser #'ffime-kana-parse
     :converter (make-ffime-kana-converter :dictionary dictionary)
     :key-chars "abcdefghijklmnopqrstuvwxyz'-,."
     :separator ""
     :finish-function #'ffime-kana-committed-text)))

(ffime-register-method
 (make-ffime-method
  :name "jpn-jpan"
  :title "jpn-jpan<"
  :description "Japanese: romaji to kana, kana to kanji with a TSV dictionary."
  :make-composer #'ffime-jpn--make-composer
  :keymap ffime-minimal-mode-map))

(provide 'ffime-method-jpn-jpan)
;;; ffime-method-jpn-jpan.el ends here
