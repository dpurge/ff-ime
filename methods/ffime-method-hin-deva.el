;;; ffime-method-hin-deva.el --- Hindi, Devanagari  -*- lexical-binding: t; -*-

(require 'ffime-core)
(require 'ffime-engine-devanagari)

(ffime-register-method
 (make-ffime-method
  :name "hin-deva"
  :title "hin-deva<"
  :description "Hindi Devanagari: phonetic keys, vowel signs, virama and clusters by context."
  :make-composer #'make-ffime-devanagari-composer
  :keymap ffime-minimal-mode-map))

(provide 'ffime-method-hin-deva)
;;; ffime-method-hin-deva.el ends here
