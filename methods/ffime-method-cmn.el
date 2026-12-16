;;; ffime-method-cmn.el --- Mandarin, Microsoft Shuangpin (shared)  -*- lexical-binding: t; -*-

;; The key scheme and the converter are the same for every script of Mandarin;
;; only the dictionary file differs.  cmn-hans.el and cmn-hant.el call
;; `ffime-cmn-register' with their own id and dictionary.
;;
;; The dictionary and cmn-punctuation.tsv are read again when the files change:
;; edit a TSV file and switch the method off and on.

(require 'ffime-core)
(require 'ffime-engine-pinyin)
(require 'ffime-engine-conversion)
(require 'ffime-engine-tones)

(defconst ffime-cmn--data-directory
  (expand-file-name "../dictionaries/"
                    (file-name-directory (or load-file-name buffer-file-name))))

(defun ffime-cmn--make-composer (dictionary-file &optional tones)
  "Return a Shuangpin composer on the TSV DICTIONARY-FILE (in dictionaries/).
With TONES, digits 1-5 after a syllable are its tone (5 neutral): the preedit
shows tone marks, the candidates are filtered by tone, and candidates are
picked with Shift+1 .. Shift+5 (or SPC) because the digits are taken.
Without TONES, ten candidates are shown and picked with 0-9: 1-9 pick the
first nine of the page and 0 picks the tenth."
  (let ((scheme (ffime-shuangpin-microsoft
                 (expand-file-name "pinyin-syllables.txt" ffime-cmn--data-directory)))
        (dictionary (ffime-dictionary-load-tsv-cached
                     (expand-file-name dictionary-file ffime-cmn--data-directory)
                     :language 'cmn)))
    (let ((converter (make-ffime-dictionary-converter :dictionary dictionary))
          (punctuation (ffime-dictionary-load-tsv-cached
                        (expand-file-name "cmn-punctuation.tsv" ffime-cmn--data-directory)
                        :separator "")))
      (if tones
          (make-ffime-conversion-composer
           :parser (lambda (keys) (ffime-tones-parse scheme keys))
           :converter (make-ffime-tone-converter :inner converter)
           :render-token #'ffime-tones-render
           :select-keys "!@#$%"
           :punctuation punctuation
           :key-chars "abcdefghijklmnopqrstuvwxyz;12345")
        (make-ffime-conversion-composer
         :parser (lambda (keys) (ffime-shuangpin-parse scheme keys))
         :converter converter
         :punctuation punctuation
         :key-chars "abcdefghijklmnopqrstuvwxyz;"
         :page-size 10
         :select-keys "1234567890")))))

(defun ffime-cmn-register (id description dictionary-file &optional tones)
  "Register the Shuangpin method ID that uses DICTIONARY-FILE; see TONES above."
  (ffime-register-method
   (make-ffime-method
    :name id
    :title (concat id "<")
    :description description
    :make-composer (lambda () (ffime-cmn--make-composer dictionary-file tones))
    :keymap ffime-minimal-mode-map)))

(provide 'ffime-method-cmn)
;;; ffime-method-cmn.el ends here
