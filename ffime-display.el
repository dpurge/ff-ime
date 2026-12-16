;;; ffime-display.el --- Preedit and candidate display  -*- lexical-binding: t; -*-

;; The preedit is shown with an overlay at point; the buffer is never
;; modified while composing (no undo entries, no temporary text).
;; The candidate list goes to the echo area so that text after point does
;; not move while typing.

(require 'subr-x)

(defgroup ffime nil "PhraseForge input methods." :group 'i18n)

(defface ffime-preedit-face '((t :underline t))
  "Face of the not-yet-committed text."
  :group 'ffime)

(defvar-local ffime--overlay nil
  "Overlay that shows the preedit in the current buffer.")

(defvar ffime--status-shown nil
  "Non-nil while we have text in the echo area that we should clear.")

(defun ffime-display-preedit (string)
  "Show STRING at point as preedit.  An empty STRING clears the display."
  (if (string-empty-p string)
      (when (overlayp ffime--overlay)
        (delete-overlay ffime--overlay))
    (unless (overlayp ffime--overlay)
      (setq ffime--overlay (make-overlay (point) (point) nil t)))
    (move-overlay ffime--overlay (point) (point))
    (overlay-put ffime--overlay 'after-string
                 (propertize string 'face 'ffime-preedit-face))))

(defun ffime-display-status (status)
  "Show STATUS (e.g. a candidate page) in the echo area.
An empty STATUS clears what we showed before, and nothing else."
  (cond
   ((not (string-empty-p status))
    (let ((message-log-max nil))
      (message "%s" status))
    (setq ffime--status-shown t))
   (ffime--status-shown
    (message nil)
    (setq ffime--status-shown nil))))

(defun ffime-display-clear ()
  "Remove the preedit and the status."
  (ffime-display-preedit "")
  (ffime-display-status ""))

(provide 'ffime-display)
;;; ffime-display.el ends here
