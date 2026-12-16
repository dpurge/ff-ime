;;; ffime-method-kor-kore-kbd.el --- Korean, Dubeolsik keyboard layout  -*- lexical-binding: t; -*-

(require 'ffime-core)
(require 'ffime-engine-hangul)

(ffime-register-method
 (make-ffime-method
  :name "kor-kore-kbd"
  :title "kor-kbd<"
  :description "Korean Hangul, Dubeolsik keyboard layout (composer-based, no syllable table)."
  :make-composer #'make-ffime-hangul-composer
  :keymap ffime-minimal-mode-map))

(provide 'ffime-method-kor-kore-kbd)
;;; ffime-method-kor-kore-kbd.el ends here
