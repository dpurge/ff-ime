;;; ffime-method-kor-kore.el --- Korean, romanization input  -*- lexical-binding: t; -*-

(require 'ffime-core)
(require 'ffime-engine-hangul-rr)

(ffime-register-method
 (make-ffime-method
  :name "kor-kore"
  :title "kor<"
  :description "Korean Hangul typed in Revised Romanization letters (hyphen marks a syllable break)."
  :make-composer #'make-ffime-hangul-rr-composer
  :keymap ffime-minimal-mode-map))

(provide 'ffime-method-kor-kore)
;;; ffime-method-kor-kore.el ends here
