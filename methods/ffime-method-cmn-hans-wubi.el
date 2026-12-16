;;; ffime-method-cmn-hans-wubi.el --- Mandarin, Simplified Han, Wubi  -*- lexical-binding: t; -*-

;; The dictionary is dictionaries/cmn-hans-wubi.tsv (read again when the file
;; changes).

(require 'ffime-core)
(require 'ffime-engine-wubi)

(defconst ffime-wubi--data-directory
  (expand-file-name "../dictionaries/"
                    (file-name-directory (or load-file-name buffer-file-name))))

(ffime-register-method
 (make-ffime-method
  :name "cmn-hans-wubi"
  :title "cmn-wubi<"
  :description "Mandarin, Simplified Han, Wubi: type 1-4 letters, pick a character or word."
  :make-composer
  (lambda ()
    (ffime-wubi-make-composer
     (expand-file-name "cmn-hans-wubi.tsv" ffime-wubi--data-directory) 'cmn
     (expand-file-name "cmn-punctuation.tsv" ffime-wubi--data-directory)))
  :keymap ffime-minimal-mode-map))

(provide 'ffime-method-cmn-hans-wubi)
;;; ffime-method-cmn-hans-wubi.el ends here
