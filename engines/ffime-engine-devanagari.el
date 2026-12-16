;;; ffime-engine-devanagari.el --- Devanagari composer  -*- lexical-binding: t; -*-

;; The composer keeps the raw keys of the word being typed.  Everything shown
;; is derived from them in two pure steps:
;;   1. `ffime-devanagari--tokens-of' cuts the keys into tokens (longest match
;;      in `ffime-devanagari--tokens'): consonant, vowel, sign, ...
;;   2. `ffime-devanagari--aksharas' folds the tokens into aksharas (syllable
;;      units), deciding by context:
;;        - a vowel key after an open consonant is a vowel sign, anywhere else
;;          it is an independent vowel;
;;        - a consonant directly after a bare consonant puts a virama between
;;          them (k + R -> क्ष); typing `a' closes a consonant without a sign;
;;        - nukta, vowel sign and marks are written in Unicode order whatever
;;          order they were typed in (kMA and kAM both give कां).
;; Backspace removes the last raw key and renders again.  There is no table of
;; conjuncts.  The key scheme is the one of the Hindi Quail table.

(require 'cl-lib)
(require 'subr-x)
(require 'ffime-composer)

;;; Data: the key scheme

(defconst ffime-devanagari--consonants
  '(("k" . "क") ("K" . "ख") ("g" . "ग") ("G" . "घ") ("f" . "ङ")
    ("c" . "च") ("C" . "छ") ("j" . "ज") ("J" . "झ") ("F" . "ञ")
    ("t" . "ट") ("T" . "ठ") ("d" . "ड") ("D" . "ढ") ("N" . "ण")
    ("w" . "त") ("W" . "थ") ("x" . "द") ("X" . "ध") ("n" . "न")
    ("p" . "प") ("P" . "फ") ("b" . "ब") ("B" . "भ") ("m" . "म")
    ("y" . "य") ("r" . "र") ("l" . "ल") ("v" . "व") ("S" . "श")
    ("R" . "ष") ("s" . "स") ("h" . "ह")))

(defconst ffime-devanagari--vowels
  '(("A" "आ" "ा") ("i" "इ" "ि") ("I" "ई" "ी") ("u" "उ" "ु") ("U" "ऊ" "ू")
    ("e" "ए" "े") ("E" "ऐ" "ै") ("o" "ओ" "ो") ("O" "औ" "ौ")
    ("q" "ऋ" "ृ") ("Q" "ॠ" "ॄ") ("L" "ऌ" "ॢ") ("LY" "ॡ" "ॣ"))
  "Vowel key, independent vowel, vowel sign.  `a' is special, see below.")

(defconst ffime-devanagari--signs
  '(("z" . "ँ") ("M" . "ं") ("H" . "ः")))

(defconst ffime-devanagari--other
  '(("0" . "०") ("1" . "१") ("2" . "२") ("3" . "३") ("4" . "४")
    ("5" . "५") ("6" . "६") ("7" . "७") ("8" . "८") ("9" . "९")
    ("." . "।") (".." . "॥") ("..." . "॰")))

(defconst ffime-devanagari--virama "्")
(defconst ffime-devanagari--nukta "़")

(defconst ffime-devanagari--tokens
  (append
   (mapcar (lambda (c) (list (car c) :consonant (cdr c)))
           ffime-devanagari--consonants)
   (mapcar (lambda (v) (list (nth 0 v) :vowel (nth 1 v) (nth 2 v)))
           ffime-devanagari--vowels)
   ;; ` before a vowel key forces the independent vowel: k`i is क + इ.
   (mapcar (lambda (v) (list (concat "`" (nth 0 v)) :independent (nth 1 v)))
           ffime-devanagari--vowels)
   (mapcar (lambda (s) (list (car s) :sign (cdr s))) ffime-devanagari--signs)
   (mapcar (lambda (o) (list (car o) :other (cdr o))) ffime-devanagari--other)
   '(("a" :a)
     ("`a" :independent "अ")
     ("`" :virama)
     ("Z" :nukta)))
  "Alist KEY -> TOKEN, a list starting with the token kind.")

(defconst ffime-devanagari--key-chars
  (apply #'string (delete-dups (apply #'append
                                      (mapcar (lambda (e) (append (car e) nil))
                                              ffime-devanagari--tokens))))
  "Every character that appears in a key of the scheme.")

;;; Step 1: keys -> tokens

(defun ffime-devanagari--tokens-of (keys)
  "Cut the string KEYS into tokens, longest key first.
A character that starts no key becomes an (:other CHAR) token."
  (let ((i 0) (n (length keys)) (tokens nil))
    (while (< i n)
      (let ((len (min 3 (- n i))) (token nil))
        (while (and (> len 0)
                    (not (setq token (cdr (assoc (substring keys i (+ i len))
                                                 ffime-devanagari--tokens)))))
          (cl-decf len))
        (unless token
          (setq len 1 token (list :other (substring keys i (1+ i)))))
        (push token tokens)
        (setq i (+ i len))))
    (nreverse tokens)))

;;; Step 2: tokens -> aksharas

(cl-defstruct (ffime-devanagari--akshara (:conc-name akshara-))
  (base "")            ; consonant, independent vowel or other text
  (consonant-p nil)
  (nukta nil)
  (vowel-sign nil)     ; vowel sign or virama
  (closed nil)         ; no vowel sign may follow any more
  (signs ""))          ; candrabindu, anusvara, visarga

(defun ffime-devanagari--open-p (akshara)
  "Non-nil if AKSHARA is a consonant that can still take a vowel sign."
  (and akshara (akshara-consonant-p akshara) (not (akshara-closed akshara))))

(defun ffime-devanagari--render-akshara (akshara)
  (concat (akshara-base akshara)
          (and (akshara-nukta akshara) ffime-devanagari--nukta)
          (akshara-vowel-sign akshara)
          (akshara-signs akshara)))

(defun ffime-devanagari--close (akshara &optional vowel-sign)
  (setf (akshara-closed akshara) t)
  (when vowel-sign (setf (akshara-vowel-sign akshara) vowel-sign)))

(defun ffime-devanagari--aksharas (tokens)
  "Fold TOKENS into a list of aksharas."
  (let ((done nil) (current nil))
    (cl-flet ((start (akshara)
                (when current (push current done))
                (setq current akshara)))
      (dolist (token tokens)
        (pcase token
          (`(:consonant ,letter)
           (when (and (ffime-devanagari--open-p current)
                      (string-empty-p (akshara-signs current)))
             (ffime-devanagari--close current ffime-devanagari--virama))
           (start (make-ffime-devanagari--akshara :base letter :consonant-p t)))
          (`(:vowel ,independent ,sign)
           (if (ffime-devanagari--open-p current)
               (ffime-devanagari--close current sign)
             (start (make-ffime-devanagari--akshara :base independent))))
          (`(:independent ,letter)
           (start (make-ffime-devanagari--akshara :base letter)))
          (`(:a)
           (if (ffime-devanagari--open-p current)
               (ffime-devanagari--close current)
             (start (make-ffime-devanagari--akshara :base "अ"))))
          (`(:sign ,mark)
           (if current
               (setf (akshara-signs current) (concat (akshara-signs current) mark))
             (start (make-ffime-devanagari--akshara :signs mark))))
          (`(:nukta)
           (if (and (ffime-devanagari--open-p current) (not (akshara-nukta current)))
               (setf (akshara-nukta current) t)
             (start (make-ffime-devanagari--akshara :nukta t))))
          (`(:virama)
           (if (ffime-devanagari--open-p current)
               (ffime-devanagari--close current ffime-devanagari--virama)
             (start (make-ffime-devanagari--akshara
                     :vowel-sign ffime-devanagari--virama))))
          (`(:other ,text)
           (start (make-ffime-devanagari--akshara :base text)))))
      (when current (push current done)))
    (nreverse done)))

(defun ffime-devanagari-render (keys)
  "Return the Devanagari text that the key string KEYS stands for."
  (mapconcat #'ffime-devanagari--render-akshara
             (ffime-devanagari--aksharas (ffime-devanagari--tokens-of keys))
             ""))

;;; Composer

(cl-defstruct ffime-devanagari-composer
  (keys ""))   ; raw keys of the word being typed

(cl-defmethod ffime-compose-key ((c ffime-devanagari-composer) key)
  (if (seq-contains-p ffime-devanagari--key-chars key)
      (progn (setf (ffime-devanagari-composer-keys c)
                   (concat (ffime-devanagari-composer-keys c) (string key)))
             nil)
    ;; Space, punctuation, other letters: end the word, then the key itself.
    (concat (ffime-compose-finish c) (string key))))

(cl-defmethod ffime-compose-backspace ((c ffime-devanagari-composer))
  (let ((keys (ffime-devanagari-composer-keys c)))
    (unless (string-empty-p keys)
      (setf (ffime-devanagari-composer-keys c) (substring keys 0 -1))
      t)))

(cl-defmethod ffime-compose-preedit ((c ffime-devanagari-composer))
  (ffime-devanagari-render (ffime-devanagari-composer-keys c)))

(cl-defmethod ffime-compose-finish ((c ffime-devanagari-composer))
  (prog1 (ffime-compose-preedit c)
    (ffime-compose-reset c)))

(cl-defmethod ffime-compose-reset ((c ffime-devanagari-composer))
  (setf (ffime-devanagari-composer-keys c) ""))

(provide 'ffime-engine-devanagari)
;;; ffime-engine-devanagari.el ends here
