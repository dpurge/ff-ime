;;; ffime-composer.el --- Composer interface  -*- lexical-binding: t; -*-

;; A composer turns a stream of keys into text.  It owns its own state
;; (a struct) and is mutated by the generics below.  The engine never looks
;; inside a composer; it only calls these five functions.

(require 'cl-lib)

(cl-defgeneric ffime-compose-key (composer key)
  "Feed KEY (a character) to COMPOSER.
Return a string to commit right now, or nil when nothing is finished yet.")

(cl-defgeneric ffime-compose-backspace (composer)
  "Undo the last key.
Return non-nil if something was undone, nil if COMPOSER was empty.")

(cl-defgeneric ffime-compose-finish (composer)
  "End the composition.  Return the string to commit (maybe \"\") and reset COMPOSER.")

(cl-defgeneric ffime-compose-reset (composer)
  "Discard everything COMPOSER holds without committing.")

(cl-defgeneric ffime-compose-preedit (composer)
  "Return the string to show as not-yet-committed text (\"\" when empty).")

(cl-defgeneric ffime-compose-status (_composer)
  "Return extra text to show after the preedit, e.g. a candidate page.
The default is no extra text."
  "")

(cl-defgeneric ffime-compose-page (_composer _direction)
  "Turn the candidate page of COMPOSER; DIRECTION is `next' or `previous'.
Return non-nil when the key was used.  The default, and a composer with
fewer than two pages, return nil: the key then goes on to Emacs."
  nil)

(cl-defgeneric ffime-compose-script (_composer _script)
  "Commit what COMPOSER holds as plain text in SCRIPT and reset it.
SCRIPT is `hiragana', `katakana' or `halfwidth' (half-width katakana).
Return the text, or nil when COMPOSER has no such notion (the key then goes
on to Emacs)."
  nil)

(cl-defgeneric ffime-compose-attach-learning (_composer _method)
  "Let COMPOSER learn picks, stored under the METHOD id.
The default does nothing: only composers that offer candidates learn."
  nil)

(provide 'ffime-composer)
;;; ffime-composer.el ends here
