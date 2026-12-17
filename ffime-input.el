;;; ffime-input.el --- Key loop of the input method  -*- lexical-binding: t; -*-

;; `input-method-function' only receives printable characters.  To also see
;; Backspace, Return, C-g ... we run our own loop: while composing, we read
;; key sequences ourselves with `ffime-mode-map' as the only active keymap.
;; A key that means nothing to us ends the composition and is handed back
;; to Emacs unchanged.

(require 'cl-lib)
(require 'ffime-composer)
(require 'ffime-display)

(defun ffime--bind-paging (map)
  "Bind the candidate paging keys in MAP: Tab and PageDown, S-Tab and PageUp.
They are not characters one types as text; `=' and `-' are left alone."
  (dolist (key '("TAB" "<next>")) (define-key map (kbd key) #'ffime-next-page))
  (dolist (key '("<backtab>" "<prior>")) (define-key map (kbd key) #'ffime-previous-page)))

(defun ffime--bind-scripts (map)
  "Bind F6, F7 and F8 in MAP: commit the typed text as plain hiragana, katakana
or half-width katakana (composers that have no kana ignore them)."
  (define-key map (kbd "<f6>") #'ffime-commit-hiragana)
  (define-key map (kbd "<f7>") #'ffime-commit-katakana)
  (define-key map (kbd "<f8>") #'ffime-commit-halfwidth-katakana))

(defvar ffime-mode-map
  (let ((map (make-sparse-keymap)))
    (ffime--bind-paging map)
    (ffime--bind-scripts map)
    (define-key map (kbd "RET") #'ffime-commit)
    (define-key map (kbd "SPC") #'ffime-commit)
    (define-key map (kbd "DEL") #'ffime-backspace)
    (define-key map (kbd "C-g") #'ffime-cancel)
    map)
  "Keys that are active while a composition is in progress.
Printable characters that are not bound here go to the composer.")

(defvar ffime-minimal-mode-map
  (let ((map (make-sparse-keymap)))
    (ffime--bind-paging map)
    (ffime--bind-scripts map)
    (define-key map (kbd "DEL") #'ffime-backspace)
    (define-key map (kbd "C-g") #'ffime-cancel)
    map)
  "Keys for composers that never swallow SPC or RET (e.g. Hangul).
Those keys end the composition and are inserted normally.")

(cl-defstruct ffime-session
  composer          ; the composer being driven
  keymap            ; keys active during this session
  (out "")          ; text to return to Emacs
  (done nil))       ; non-nil ends the loop

(defvar ffime--session nil
  "The `ffime-session' of the running loop (bound only inside it).")

(defun ffime--emit (string)
  "Append STRING (may be nil) to the text returned to Emacs."
  (when string
    (setf (ffime-session-out ffime--session)
          (concat (ffime-session-out ffime--session) string))))

(defun ffime--composer ()
  (ffime-session-composer ffime--session))

;;; Commands bound in `ffime-mode-map'

(defun ffime-commit ()
  "Commit the preedit and end the composition."
  (interactive)
  (ffime--emit (ffime-compose-finish (ffime--composer)))
  (setf (ffime-session-done ffime--session) t))

(defun ffime-backspace ()
  "Delete the last key of the preedit; with an empty preedit pass DEL on."
  (interactive)
  (unless (ffime-compose-backspace (ffime--composer))
    (ffime--pass-through (vector last-command-event))))

(defun ffime-cancel ()
  "Discard the preedit and end the composition."
  (interactive)
  (ffime-compose-reset (ffime--composer))
  (setf (ffime-session-done ffime--session) t))

(defun ffime--page (direction)
  "Turn the candidate page; with no second page pass the key on to Emacs."
  (unless (ffime-compose-page (ffime--composer) direction)
    (ffime--pass-through (vector last-command-event))))

(defun ffime-next-page ()
  "Show the next page of candidates."
  (interactive)
  (ffime--page 'next))

(defun ffime-previous-page ()
  "Show the previous page of candidates."
  (interactive)
  (ffime--page 'previous))

(defun ffime--commit-script (script)
  "Commit the typed text as plain SCRIPT; with no such notion pass the key on."
  (if-let* ((text (ffime-compose-script (ffime--composer) script)))
      (progn (ffime--emit text)
             (setf (ffime-session-done ffime--session) t))
    (ffime--pass-through (vector last-command-event))))

(defun ffime-commit-hiragana ()
  "Commit the typed text as plain hiragana."
  (interactive)
  (ffime--commit-script 'hiragana))

(defun ffime-commit-katakana ()
  "Commit the typed text as plain katakana."
  (interactive)
  (ffime--commit-script 'katakana))

(defun ffime-commit-halfwidth-katakana ()
  "Commit the typed text as half-width katakana."
  (interactive)
  (ffime--commit-script 'halfwidth))

(defun ffime--pass-through (keys)
  "Commit the preedit, give KEYS back to Emacs and end the composition."
  (ffime--emit (ffime-compose-finish (ffime--composer)))
  (setq unread-command-events
        (append (listify-key-sequence keys) unread-command-events))
  (setf (ffime-session-done ffime--session) t))

;;; The loop

(defun ffime--printable-char-p (key)
  (and (characterp key) (>= key 32) (/= key 127)))

(defun ffime--step (keys)
  "Handle the key sequence KEYS read inside the loop."
  (let ((command (lookup-key (ffime-session-keymap ffime--session) keys)))
    (cond
     ((commandp command)
      (let ((last-command-event (aref keys (1- (length keys)))))
        (call-interactively command)))
     ((and (= (length keys) 1) (ffime--printable-char-p (aref keys 0)))
      (ffime--emit (ffime-compose-key (ffime--composer) (aref keys 0))))
     (t (ffime--pass-through keys)))))

(defun ffime-run-session (composer key keymap)
  "Run a composition on COMPOSER starting with KEY, using KEYMAP.
Return the text to insert."
  (let* ((ffime--session (make-ffime-session :composer composer :keymap keymap))
         (input-method-function nil)        ; do not recurse into ourselves
         (overriding-terminal-local-map keymap)
         (echo-keystrokes 0)
         (help-char nil))
    (unwind-protect
        (condition-case nil                 ; C-g typed on a real keyboard
            (progn
              (ffime--emit (ffime-compose-key composer key))
              (while (not (or (ffime-session-done ffime--session)
                              (string-empty-p (ffime-compose-preedit composer))))
                ;; Show already finished syllables too, not only the open one.
                (ffime-display-preedit (concat (ffime-session-out ffime--session)
                                               (ffime-compose-preedit composer)))
                (ffime-display-status (ffime-compose-status composer))
                (ffime--step (read-key-sequence nil))))
          (quit (ffime-compose-reset composer)))
      (ffime-display-clear))
    (ffime-session-out ffime--session)))

(provide 'ffime-input)
;;; ffime-input.el ends here
