;;; ffime-engine-hangul.el --- Hangul composer (Dubeolsik)  -*- lexical-binding: t; -*-

;; The composer keeps the raw jamo of the syllable being typed, e.g. (ㅎ ㅏ ㄴ).
;; Everything else is derived from that list:
;;   - `ffime-hangul--parse'  splits it into initial/medial/final or fails,
;;   - `ffime-hangul--render' turns it into one Unicode syllable by arithmetic.
;; Adding a key appends a jamo; if the list is then no longer one syllable the
;; previous syllable is committed.  Backspace removes the last raw jamo, so
;; 화 goes back to 호, not to nothing.  There is no syllable table.

(require 'cl-lib)
(require 'seq)
(require 'ffime-composer)

;;; Data: Unicode order of the three syllable parts

(defconst ffime-hangul--initials "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ")
(defconst ffime-hangul--vowels "ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ")
(defconst ffime-hangul--finals "ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ"
  "Final consonants in Unicode order.
The empty final is index 0, so these start at 1.")

;;; Data: keyboard layout and combinations

(defconst ffime-hangul--layout
  '((?q . ?ㅂ) (?w . ?ㅈ) (?e . ?ㄷ) (?r . ?ㄱ) (?t . ?ㅅ)
    (?a . ?ㅁ) (?s . ?ㄴ) (?d . ?ㅇ) (?f . ?ㄹ) (?g . ?ㅎ)
    (?z . ?ㅋ) (?x . ?ㅌ) (?c . ?ㅊ) (?v . ?ㅍ)
    (?Q . ?ㅃ) (?W . ?ㅉ) (?E . ?ㄸ) (?R . ?ㄲ) (?T . ?ㅆ)
    (?y . ?ㅛ) (?u . ?ㅕ) (?i . ?ㅑ) (?o . ?ㅐ) (?p . ?ㅔ)
    (?h . ?ㅗ) (?j . ?ㅓ) (?k . ?ㅏ) (?l . ?ㅣ)
    (?b . ?ㅠ) (?n . ?ㅜ) (?m . ?ㅡ)
    (?O . ?ㅒ) (?P . ?ㅖ))
  "Dubeolsik: typed character -> compatibility jamo.")

(defconst ffime-hangul--vowel-pairs
  '(((?ㅗ . ?ㅏ) . ?ㅘ) ((?ㅗ . ?ㅐ) . ?ㅙ) ((?ㅗ . ?ㅣ) . ?ㅚ)
    ((?ㅜ . ?ㅓ) . ?ㅝ) ((?ㅜ . ?ㅔ) . ?ㅞ) ((?ㅜ . ?ㅣ) . ?ㅟ)
    ((?ㅡ . ?ㅣ) . ?ㅢ))
  "Two vowels typed in a row that form one compound vowel.")

(defconst ffime-hangul--final-pairs
  '(((?ㄱ . ?ㅅ) . ?ㄳ) ((?ㄴ . ?ㅈ) . ?ㄵ) ((?ㄴ . ?ㅎ) . ?ㄶ)
    ((?ㄹ . ?ㄱ) . ?ㄺ) ((?ㄹ . ?ㅁ) . ?ㄻ) ((?ㄹ . ?ㅂ) . ?ㄼ)
    ((?ㄹ . ?ㅅ) . ?ㄽ) ((?ㄹ . ?ㅌ) . ?ㄾ) ((?ㄹ . ?ㅍ) . ?ㄿ)
    ((?ㄹ . ?ㅎ) . ?ㅀ) ((?ㅂ . ?ㅅ) . ?ㅄ))
  "Two consonants typed in a row that form one compound final.")

;;; Pure functions on jamo lists

(defun ffime-hangul--vowel-p (jamo) (seq-contains-p ffime-hangul--vowels jamo))
(defun ffime-hangul--consonant-p (jamo) (seq-contains-p ffime-hangul--initials jamo))

(defun ffime-hangul--parse (jamos)
  "Split JAMOS into (INITIAL MEDIAL FINAL), or nil if they are not one block.
Each part is a jamo or nil.  A lone consonant or lone vowel is a valid block."
  (let ((rest jamos) initial medial final)
    (when (and rest (ffime-hangul--consonant-p (car rest)))
      (setq initial (pop rest)))
    (when (and rest (ffime-hangul--vowel-p (car rest)))
      (setq medial (pop rest))
      (when-let* ((pair (and rest (assoc (cons medial (car rest))
                                         ffime-hangul--vowel-pairs))))
        (pop rest)
        (setq medial (cdr pair))))
    (when (and initial medial rest)
      (setq final (pop rest))
      (when rest
        (let ((pair (assoc (cons final (car rest)) ffime-hangul--final-pairs)))
          (when pair
            (pop rest)
            (setq final (cdr pair))))))
    (when (and (null rest)
               (or (null final) (seq-contains-p ffime-hangul--finals final)))
      (list initial medial final))))

(defun ffime-hangul--render (jamos)
  "Return JAMOS as one syllable string (\"\" for no jamos or an invalid block)."
  (pcase (ffime-hangul--parse jamos)
    (`(,initial ,medial ,final)
     (cond
      ((and initial medial)
       (string (+ #xAC00
                  (* (+ (* (seq-position ffime-hangul--initials initial) 21)
                        (seq-position ffime-hangul--vowels medial))
                     28)
                  (if final (1+ (seq-position ffime-hangul--finals final)) 0))))
      (initial (string initial))
      (medial (string medial))
      (t "")))
    (_ "")))

;;; Composer

(cl-defstruct ffime-hangul-composer
  (jamos nil))   ; raw jamo of the current syllable, in typing order

(defun ffime-hangul--has-vowel-p (jamos)
  (seq-some #'ffime-hangul--vowel-p jamos))

(defun ffime-hangul--feed (composer jamo)
  "Add the raw JAMO to COMPOSER.  Return a finished syllable to commit, or nil.
Used by every front end (keyboard layout, romanization)."
  (let ((jamos (ffime-hangul-composer-jamos composer)))
    (cond
     ;; Still one syllable.
     ((ffime-hangul--parse (append jamos (list jamo)))
      (setf (ffime-hangul-composer-jamos composer) (append jamos (list jamo)))
      nil)
     ;; 한 + ㅏ: the last consonant leaves the syllable and starts the next.
     ((and (ffime-hangul--vowel-p jamo)
           (ffime-hangul--has-vowel-p (butlast jamos)))
      (prog1 (ffime-hangul--render (butlast jamos))
        (setf (ffime-hangul-composer-jamos composer)
              (list (car (last jamos)) jamo))))
     ;; Otherwise commit the syllable and start a new one.
     (t
      (prog1 (ffime-hangul--render jamos)
        (setf (ffime-hangul-composer-jamos composer) (list jamo)))))))

(cl-defmethod ffime-compose-key ((c ffime-hangul-composer) key)
  (if-let* ((jamo (alist-get key ffime-hangul--layout)))
      (ffime-hangul--feed c jamo)
    ;; Not a Hangul key: finish the syllable, then the key itself.
    (concat (ffime-compose-finish c) (string key))))

(cl-defmethod ffime-compose-backspace ((c ffime-hangul-composer))
  (when (ffime-hangul-composer-jamos c)
    (setf (ffime-hangul-composer-jamos c) (butlast (ffime-hangul-composer-jamos c)))
    t))

(cl-defmethod ffime-compose-preedit ((c ffime-hangul-composer))
  (ffime-hangul--render (ffime-hangul-composer-jamos c)))

(cl-defmethod ffime-compose-finish ((c ffime-hangul-composer))
  (prog1 (ffime-compose-preedit c)
    (ffime-compose-reset c)))

(cl-defmethod ffime-compose-reset ((c ffime-hangul-composer))
  (setf (ffime-hangul-composer-jamos c) nil))

(provide 'ffime-engine-hangul)
;;; ffime-engine-hangul.el ends here
