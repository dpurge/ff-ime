;;; ffime-engine-tones.el --- Tone digits for Shuangpin, tone-aware candidates  -*- lexical-binding: t; -*-

;; Three small parts, each usable alone:
;;   `ffime-tones-parse'      Shuangpin keys with tone digits (ni3hk3) -> slots
;;                            whose tokens carry (:tone N); 5 is the neutral tone.
;;   `ffime-tones-render'     a token -> its syllable with the tone mark (nǐ).
;;   `ffime-tone-converter'   wraps another converter and keeps the candidates
;;                            whose tones match the typed ones.  A syllable typed
;;                            without a digit matches any tone.  When nothing
;;                            matches, all candidates stay: you are never stuck.
;; The tones of a dictionary entry are read from its `transcription' (tone
;; marks; an unmarked syllable is neutral), aligned with its code.  An entry
;; whose transcription cannot be aligned with its code is never filtered out.

(require 'cl-lib)
(require 'subr-x)
(require 'ffime-converter)
(require 'ffime-engine-pinyin)

(defconst ffime-tones--marked
  '((?ā ?a 1) (?á ?a 2) (?ǎ ?a 3) (?à ?a 4)
    (?ē ?e 1) (?é ?e 2) (?ě ?e 3) (?è ?e 4)
    (?ī ?i 1) (?í ?i 2) (?ǐ ?i 3) (?ì ?i 4)
    (?ō ?o 1) (?ó ?o 2) (?ǒ ?o 3) (?ò ?o 4)
    (?ū ?u 1) (?ú ?u 2) (?ǔ ?u 3) (?ù ?u 4)
    (?ǖ ?v 1) (?ǘ ?v 2) (?ǚ ?v 3) (?ǜ ?v 4))
  "Marked vowel -> (plain vowel, tone); the umlaut vowel is plain v.")

(defconst ffime-tones--marks
  '((?a . "āáǎà") (?e . "ēéěè") (?i . "īíǐì") (?o . "ōóǒò")
    (?u . "ūúǔù") (?v . "ǖǘǚǜ"))
  "Plain vowel -> its four marked forms.")

;;; Rendering

(defun ffime-tones--mark-position (syllable)
  "Return the index of the vowel of SYLLABLE that carries the tone mark."
  (or (string-match "[ae]" syllable)
      (and (string-match-p "ou" syllable) (string-match "o" syllable))
      (cl-position-if (lambda (char) (memq char '(?i ?o ?u ?v))) syllable
                      :from-end t)))

(defun ffime-tones-mark (syllable tone)
  "Return SYLLABLE (v for the umlaut) written with the mark of TONE (1-5).
Tone 5 and nil give the plain syllable; the umlaut is written ü."
  (let ((position (and (memq tone '(1 2 3 4)) (ffime-tones--mark-position syllable))))
    (string-replace
     "v" "ü"
     (if position
         (concat (substring syllable 0 position)
                 (string (aref (cdr (assq (aref syllable position) ffime-tones--marks))
                               (1- tone)))
                 (substring syllable (1+ position)))
       syllable))))

(defun ffime-tones-render (token)
  "Return the text of the syllable TOKEN with the mark of its tone."
  (ffime-tones-mark (ffime-token-text token)
                    (plist-get (ffime-token-features token) :tone)))

;;; Parsing

(defun ffime-tones-parse (scheme keys)
  "Parse KEYS, Shuangpin letters and tone digits 1-5, with SCHEME.
A digit follows the two keys of its syllable.  Return (SLOTS . PENDING) as
`ffime-shuangpin-parse' does, with (:tone N) on the tokens, or nil."
  (let ((letters "") (tones nil) (valid t))
    (seq-doseq (key keys)
      (cond
       ((and (>= key ?1) (<= key ?5))
        (let ((syllable (1- (/ (length letters) 2))))
          (if (or (cl-oddp (length letters)) (< syllable 0) (assq syllable tones))
              (setq valid nil)
            (push (cons syllable (- key ?0)) tones))))
       (t (setq letters (concat letters (string key))))))
    (when-let* ((valid valid)
                (parsed (ffime-shuangpin-parse scheme letters)))
      (let ((index 0))
        (dolist (slot (car parsed))
          (when-let* ((tone (cdr (assq index tones))))
            (dolist (token slot)
              (setf (ffime-token-features token) (list :tone tone))))
          (setq index (1+ index))))
      parsed)))

;;; Tones of a dictionary entry

(defun ffime-tones-of-entry (code transcription)
  "Return the tones (1-5) of the syllables of CODE, read from TRANSCRIPTION.
Return nil when TRANSCRIPTION is empty or does not spell CODE."
  (when (and transcription (not (string-empty-p transcription)))
    (let* ((units (split-string code " " t))
           (chars (cl-loop for char across transcription
                           unless (memq char '(?\s ?' ?-))
                           collect (let ((marked (assq char ffime-tones--marked)))
                                     (cons (if marked (nth 1 marked)
                                             (if (eq char ?ü) ?v (downcase char)))
                                           (nth 2 marked)))))
           (tones nil))
      (catch 'misaligned
        (dolist (unit units)
          (let ((tone 5))
            (seq-doseq (expected unit)
              (let ((char (pop chars)))
                (unless (and char (eq (car char) expected)) (throw 'misaligned nil))
                (when (cdr char) (setq tone (cdr char)))))
            (push tone tones)))
        (and (null chars) (nreverse tones))))))

;;; Converter

(cl-defstruct ffime-tone-converter
  inner)   ; converter that knows nothing about tones

(defun ffime-tones--matches-p (candidate typed)
  "Non-nil when CANDIDATE's tones agree with the TYPED tones (nil = any)."
  (let* ((entry (ffime-candidate-source candidate))
         (tones (and entry (ffime-tones-of-entry
                            (ffime-entry-code entry)
                            (ffime-candidate-transcription candidate)))))
    (or (null tones)
        (cl-every (lambda (want have) (or (null want) (eql want have)))
                  typed tones))))

(cl-defmethod ffime-convert ((converter ffime-tone-converter) input)
  (let* ((candidates (ffime-convert (ffime-tone-converter-inner converter) input))
         (typed (mapcar (lambda (slot)
                          (plist-get (ffime-token-features (car slot)) :tone))
                        input)))
    (if (cl-notany #'identity typed)
        candidates
      (or (cl-remove-if-not (lambda (c) (ffime-tones--matches-p c typed)) candidates)
          candidates))))

(provide 'ffime-engine-tones)
;;; ffime-engine-tones.el ends here
