;;; ffime-method-toy.el --- Demo method  -*- lexical-binding: t; -*-

(require 'ffime-core)
(require 'ffime-engine-toy)

(ffime-register-method
 (make-ffime-method
  :name "ffime-toy"
  :title "toy<"
  :description "Demo: type letters, RET or SPC commits them upcased, ; commits at once."
  :make-composer #'make-ffime-toy-composer))

(provide 'ffime-method-toy)
;;; ffime-method-toy.el ends here
