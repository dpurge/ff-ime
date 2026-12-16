;;; ffime-engine-hangul-rr.el --- Hangul typed in romanization  -*- lexical-binding: t; -*-

;; Letters follow Revised Romanization, read letter by letter:
;;   - a consonant before a vowel is an initial (g k n d t r m b p s j ch h ...),
;;     a consonant anywhere else is a final (k n t l m p ng ...);
;;   - g/k, d/t, b/p all give ㄱ ㄷ ㅂ as a final, r and l are both ㄹ;
;;   - ng, kh, th, ph are final-only: ㅇ ㅋ ㅌ ㅍ;
;;   - ㅇ before a vowel is silent and added automatically at the start of a
;;     word and after another vowel; after a final consonant a hyphen marks
;;     the boundary: hanguk-eo = 한국어, while hangugeo = 한구거;
;;   - a hyphen that is not before a vowel is an ordinary hyphen.
;; Writing the letters of the spelling (habnida = 합니다), not of the
;; pronunciation (hamnida = 함니다).
;;
;; Two pure steps, like the Devanagari composer: `ffime-hangul-rr-jamos' turns
;; the raw keys into jamo, and the Hangul composer's syllable builder joins
;; them.  The whole word stays in the preedit; backspace removes one key.

(require 'cl-lib)
(require 'subr-x)
(require 'ffime-composer)
(require 'ffime-engine-hangul)

;;; Data

(defconst ffime-hangul-rr--vowels
  '(("yae" . ?ㅒ) ("yeo" . ?ㅕ) ("wae" . ?ㅙ)
    ("ya" . ?ㅑ) ("ye" . ?ㅖ) ("yo" . ?ㅛ) ("yu" . ?ㅠ)
    ("wa" . ?ㅘ) ("we" . ?ㅞ) ("wo" . ?ㅝ) ("wi" . ?ㅟ)
    ("ae" . ?ㅐ) ("eo" . ?ㅓ) ("eu" . ?ㅡ) ("oe" . ?ㅚ) ("ui" . ?ㅢ)
    ("a" . ?ㅏ) ("e" . ?ㅔ) ("i" . ?ㅣ) ("o" . ?ㅗ) ("u" . ?ㅜ))
  "Vowel letters; the longest match wins.")

(defconst ffime-hangul-rr--initials
  '(("kk" . ?ㄲ) ("tt" . ?ㄸ) ("pp" . ?ㅃ) ("ss" . ?ㅆ) ("jj" . ?ㅉ) ("ch" . ?ㅊ)
    ("g" . ?ㄱ) ("n" . ?ㄴ) ("d" . ?ㄷ) ("r" . ?ㄹ) ("l" . ?ㄹ) ("m" . ?ㅁ)
    ("b" . ?ㅂ) ("s" . ?ㅅ) ("j" . ?ㅈ) ("k" . ?ㅋ) ("t" . ?ㅌ) ("p" . ?ㅍ)
    ("h" . ?ㅎ))
  "Consonant before a vowel.")

(defconst ffime-hangul-rr--finals
  '(("kk" . ?ㄲ) ("ss" . ?ㅆ) ("ng" . ?ㅇ) ("kh" . ?ㅋ) ("th" . ?ㅌ) ("ph" . ?ㅍ)
    ("ch" . ?ㅊ) ("g" . ?ㄱ) ("k" . ?ㄱ) ("n" . ?ㄴ) ("d" . ?ㄷ) ("t" . ?ㄷ)
    ("r" . ?ㄹ) ("l" . ?ㄹ) ("m" . ?ㅁ) ("b" . ?ㅂ) ("p" . ?ㅂ) ("s" . ?ㅅ)
    ("j" . ?ㅈ) ("h" . ?ㅎ))
  "Consonant anywhere but before a vowel.")

(defconst ffime-hangul-rr--final-only '("ng" "kh" "th" "ph")
  "Consonant spellings that are never an initial.  Before a vowel they split.")

(defconst ffime-hangul-rr--key-chars
  (concat (apply #'string
                 (delete-dups
                  (apply #'append
                         (mapcar (lambda (entry) (append (car entry) nil))
                                 (append ffime-hangul-rr--vowels
                                         ffime-hangul-rr--initials
                                         ffime-hangul-rr--finals)))))
          "-")
  "Every character the scheme uses, and the hyphen.")

;;; Step 1: keys -> jamo (characters) and literal strings

(defun ffime-hangul-rr--match (table keys i)
  "Return the (SPELLING . JAMO) of TABLE that is the longest match at I of KEYS."
  (let ((best nil))
    (dolist (entry table best)
      (let ((spelling (car entry)))
        (when (and (string-prefix-p spelling (substring keys i))
                   (or (null best) (> (length spelling) (length (car best)))))
          (setq best entry))))))

(defun ffime-hangul-rr--vowel-at-p (keys i)
  (and (< i (length keys)) (ffime-hangul-rr--match ffime-hangul-rr--vowels keys i)))

(defun ffime-hangul-rr--consonant (keys i has-vowel)
  "Return (JAMO WIDTH ROLE) for the consonant at I of KEYS, or nil."
  (let ((candidates (cl-remove-if-not
                     (lambda (entry) (string-prefix-p (car entry) (substring keys i)))
                     (append ffime-hangul-rr--finals ffime-hangul-rr--initials))))
    (cl-dolist (spelling (sort (delete-dups (mapcar #'car candidates))
                               (lambda (a b) (> (length a) (length b)))))
      (let* ((end (+ i (length spelling)))
             (role (cond ((ffime-hangul-rr--vowel-at-p keys end) :initial)
                         (has-vowel :final)
                         (t :initial)))
             (jamo (cdr (assoc spelling (if (eq role :initial)
                                            ffime-hangul-rr--initials
                                          ffime-hangul-rr--finals)))))
        (when (and jamo
                   (not (and (eq role :initial)
                             (member spelling ffime-hangul-rr--final-only))))
          (cl-return (list jamo (length spelling) role)))))))

(defun ffime-hangul-rr-jamos (keys)
  "Turn the romanization KEYS into a list of jamo characters and literal strings."
  (let ((i 0) (n (length keys)) (out nil) (initial-present nil) (has-vowel nil))
    (while (< i n)
      (let ((vowel (ffime-hangul-rr--vowel-at-p keys i)))
        (cond
         (vowel
          (when has-vowel (setq initial-present nil))
          (unless initial-present (push ?ㅇ out))
          (push (cdr vowel) out)
          (setq initial-present t has-vowel t)
          (cl-incf i (length (car vowel))))
         ((and (eq (aref keys i) ?-) (ffime-hangul-rr--vowel-at-p keys (1+ i)))
          (setq initial-present nil has-vowel nil)
          (cl-incf i))
         (t
          (if-let* ((consonant (ffime-hangul-rr--consonant keys i has-vowel)))
              (pcase-let ((`(,jamo ,width ,role) consonant))
                (push jamo out)
                (when (eq role :initial)
                  (setq initial-present t has-vowel nil))
                (cl-incf i width))
            (push (string (aref keys i)) out)
            (setq initial-present nil has-vowel nil)
            (cl-incf i))))))
    (nreverse out)))

;;; Step 2: jamo -> syllables

(defun ffime-hangul-rr-render (keys)
  "Return the Hangul text that the romanization KEYS stand for."
  (let ((composer (make-ffime-hangul-composer)) (text ""))
    (dolist (item (ffime-hangul-rr-jamos keys))
      (setq text (concat text
                         (if (stringp item)
                             (concat (ffime-compose-finish composer) item)
                           (ffime-hangul--feed composer item)))))
    (concat text (ffime-compose-finish composer))))

;;; Composer

(cl-defstruct ffime-hangul-rr-composer
  (keys ""))   ; raw keys of the word being typed

(cl-defmethod ffime-compose-key ((c ffime-hangul-rr-composer) key)
  (if (seq-contains-p ffime-hangul-rr--key-chars key)
      (progn (setf (ffime-hangul-rr-composer-keys c)
                   (concat (ffime-hangul-rr-composer-keys c) (string key)))
             nil)
    ;; Space, punctuation, other letters: end the word, then the key itself.
    (concat (ffime-compose-finish c) (string key))))

(cl-defmethod ffime-compose-backspace ((c ffime-hangul-rr-composer))
  (let ((keys (ffime-hangul-rr-composer-keys c)))
    (unless (string-empty-p keys)
      (setf (ffime-hangul-rr-composer-keys c) (substring keys 0 -1))
      t)))

(cl-defmethod ffime-compose-preedit ((c ffime-hangul-rr-composer))
  (ffime-hangul-rr-render (ffime-hangul-rr-composer-keys c)))

(cl-defmethod ffime-compose-finish ((c ffime-hangul-rr-composer))
  (prog1 (ffime-compose-preedit c)
    (ffime-compose-reset c)))

(cl-defmethod ffime-compose-reset ((c ffime-hangul-rr-composer))
  (setf (ffime-hangul-rr-composer-keys c) ""))

(provide 'ffime-engine-hangul-rr)
;;; ffime-engine-hangul-rr.el ends here
