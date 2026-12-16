;;; ffime-method-signs.el --- Sign methods (shared)  -*- lexical-binding: t; -*-

;; Each sign method is an id and a dictionary file; the machinery is the same.
;; The dictionary is read every time the method is activated.

(require 'ffime-core)
(require 'ffime-engine-signs)

(defconst ffime-signs--data-directory
  (expand-file-name "../dictionaries/"
                    (file-name-directory (or load-file-name buffer-file-name))))

(defun ffime-signs-register (id language description dictionary-file)
  "Register the sign method ID for LANGUAGE (a symbol) on DICTIONARY-FILE."
  (ffime-register-method
   (make-ffime-method
    :name id
    :title (concat id "<")
    :description description
    :make-composer
    (lambda ()
      (ffime-signs-make-composer
       (expand-file-name dictionary-file ffime-signs--data-directory) language))
    :keymap ffime-minimal-mode-map)))

(provide 'ffime-method-signs)
;;; ffime-method-signs.el ends here
