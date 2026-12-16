;;; ffime-engine-toy.el --- Smallest possible composer  -*- lexical-binding: t; -*-

;; Collects keys, shows them as typed, commits them upcased.  A ";" commits
;; at once.  It exists to prove the engine and to be copied as a template.

(require 'cl-lib)
(require 'ffime-composer)

(cl-defstruct ffime-toy-composer
  (keys nil))   ; typed characters, newest first

(cl-defmethod ffime-compose-key ((c ffime-toy-composer) key)
  (if (eq key ?\;)
      (ffime-compose-finish c)
    (push key (ffime-toy-composer-keys c))
    nil))

(cl-defmethod ffime-compose-backspace ((c ffime-toy-composer))
  (when (ffime-toy-composer-keys c)
    (pop (ffime-toy-composer-keys c))
    t))

(cl-defmethod ffime-compose-preedit ((c ffime-toy-composer))
  (concat (reverse (ffime-toy-composer-keys c))))

(cl-defmethod ffime-compose-finish ((c ffime-toy-composer))
  (prog1 (upcase (ffime-compose-preedit c))
    (ffime-compose-reset c)))

(cl-defmethod ffime-compose-reset ((c ffime-toy-composer))
  (setf (ffime-toy-composer-keys c) nil))

(provide 'ffime-engine-toy)
;;; ffime-engine-toy.el ends here
