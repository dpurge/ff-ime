;;; ffime-converter.el --- Conversion interface and dictionary converter  -*- lexical-binding: t; -*-

;; A converter turns a normalized input into candidates.  The input is a list
;; of SLOTS, one per unit the parser recognized; a slot is a list of
;; alternative `ffime-token's (usually one).  The converter never sees
;; keyboard keys, so any parser can feed the same dictionary.

(require 'cl-lib)
(require 'ffime-dictionary)
(require 'ffime-candidates)

(cl-defstruct ffime-token
  text       ; "ni"
  type       ; 'pinyin-syllable
  features)  ; plist, e.g. (:tone 3)

(cl-defgeneric ffime-convert (converter input)
  "Return a ranked list of `ffime-candidate' for INPUT (a list of slots).")

(cl-defstruct ffime-dictionary-converter
  dictionary
  (limit 200)             ; cap on completion entries collected
  (max-combinations 50))  ; cap on slot alternatives tried together

(defun ffime-converter--unit-lists (slots limit)
  "Return every way to pick one token text from each of SLOTS, at most LIMIT."
  (let ((lists '(nil)))
    (dolist (slot slots)
      (setq lists
            (cl-loop for prefix in lists
                     append (cl-loop for token in slot
                                     collect (append prefix
                                                     (list (ffime-token-text token)))))))
    (seq-take lists limit)))

(cl-defmethod ffime-convert ((converter ffime-dictionary-converter) input)
  "Exact matches first, then entries that merely start with INPUT."
  (let* ((dictionary (ffime-dictionary-converter-dictionary converter))
         (unit-lists (ffime-converter--unit-lists
                      input (ffime-dictionary-converter-max-combinations converter)))
         (exact (cl-loop for units in unit-lists
                         append (ffime-dictionary-exact dictionary units)))
         (completions (cl-loop for units in unit-lists
                               append (ffime-dictionary-prefix
                                       dictionary units
                                       (ffime-dictionary-converter-limit converter)))))
    (ffime-candidates-dedupe
     (append
      (ffime-candidates-rank (ffime-candidates-from-entries exact))
      (ffime-candidates-rank
       (ffime-candidates-from-entries
        (cl-remove-if (lambda (entry) (memq entry exact)) completions)))))))

(provide 'ffime-converter)
;;; ffime-converter.el ends here
