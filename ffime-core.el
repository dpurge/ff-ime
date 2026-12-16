;;; ffime-core.el --- Methods, registry and activation  -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'ffime-composer)
(require 'ffime-input)

(cl-defstruct ffime-method
  name            ; string, e.g. "ffime-toy"
  title           ; mode-line indicator
  description
  make-composer   ; function of no arguments returning a fresh composer
  keymap)         ; keys active while composing; nil means `ffime-mode-map'

(cl-defstruct ffime-state
  method
  composer)

(defvar ffime-methods (make-hash-table :test #'equal)
  "Registered `ffime-method' objects by name.")

(defvar-local ffime-current-state nil
  "`ffime-state' of the input method active in this buffer.")

(defun ffime-register-method (method)
  "Register METHOD so that `set-input-method' offers it."
  (puthash (ffime-method-name method) method ffime-methods)
  (register-input-method (ffime-method-name method) "UTF-8" #'ffime--activate
                         (ffime-method-title method)
                         (ffime-method-description method)))

(defun ffime--activate (name)
  "Activate the method called NAME in the current buffer."
  (let ((method (or (gethash name ffime-methods)
                    (error "No ffime method named %S" name))))
    (setq ffime-current-state
          (make-ffime-state :method method
                            :composer (funcall (ffime-method-make-composer method))))
    (ffime-compose-attach-learning (ffime-state-composer ffime-current-state) name)
    (setq-local input-method-function #'ffime-input-method)
    (setq-local deactivate-current-input-method-function #'ffime--deactivate)))

(defun ffime--deactivate ()
  (ffime-display-clear)
  (setq ffime-current-state nil)
  (kill-local-variable 'input-method-function))

(defun ffime-input-method (key)
  "Value of `input-method-function': return the events to insert for KEY."
  (if (or overriding-terminal-local-map overriding-local-map
          (not ffime-current-state)
          (not (ffime--printable-char-p key)))
      (list key)
    (append (ffime-run-session
             (ffime-state-composer ffime-current-state) key
             (or (ffime-method-keymap (ffime-state-method ffime-current-state))
                 ffime-mode-map))
            nil)))

(provide 'ffime-core)
;;; ffime-core.el ends here
