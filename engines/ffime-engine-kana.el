;;; ffime-engine-kana.el --- Romaji to kana, kana to kanji  -*- lexical-binding: t; -*-

;; Two independent parts that the conversion composer glues together:
;;   `ffime-kana-parse'      romaji keys -> hiragana, one token per character,
;;                           plus the romaji still waiting for more keys.
;;   `ffime-kana-converter'  kana -> candidates: dictionary matches first, then
;;                           the kana as typed, then its katakana, then
;;                           dictionary entries that merely start with it.
;; The dictionary uses the empty separator: one unit per kana character.
;; Whole-input lookup only; segmenting a sentence into words comes later.
;;
;; Romaji handled: Hepburn and kunrei spellings (shi/si, chi/ti, tsu/tu ...),
;; yoon (kya, sha, ja ...), double consonants (kka -> っか, tchi -> っち),
;; n before a consonant, nn, n' (ん), "-" (ー), small kana via x or l (xtu, xya).

(require 'cl-lib)
(require 'subr-x)
(require 'ffime-converter)
(require 'ffime-engine-conversion)
(require 'ffime-engine-segment)

;;; Data: the romaji table is built from rows, not written out in full

(defconst ffime-kana--rows
  '(("" "あいうえお") ("k" "かきくけこ") ("g" "がぎぐげご") ("s" "さしすせそ")
    ("z" "ざじずぜぞ") ("t" "たちつてと") ("d" "だぢづでど") ("n" "なにぬねの")
    ("h" "はひふへほ") ("b" "ばびぶべぼ") ("p" "ぱぴぷぺぽ") ("m" "まみむめも")
    ("r" "らりるれろ") ("x" "ぁぃぅぇぉ") ("l" "ぁぃぅぇぉ"))
  "Consonant and the kana for a i u e o.")

(defconst ffime-kana--yoon-prefixes
  '(("ky" . "き") ("gy" . "ぎ") ("sy" . "し") ("sh" . "し") ("zy" . "じ")
    ("j" . "じ") ("jy" . "じ") ("ty" . "ち") ("ch" . "ち") ("cy" . "ち")
    ("dy" . "ぢ") ("ny" . "に") ("hy" . "ひ") ("by" . "び") ("py" . "ぴ")
    ("my" . "み") ("ry" . "り"))
  "Prefix and its kana; a u o e add small ゃ ゅ ょ ぇ.")

(defconst ffime-kana--single
  '(("ya" . "や") ("yu" . "ゆ") ("yo" . "よ")
    ("wa" . "わ") ("wo" . "を") ("wi" . "うぃ") ("we" . "うぇ")
    ("shi" . "し") ("chi" . "ち") ("tsu" . "つ") ("fu" . "ふ") ("ji" . "じ")
    ("fa" . "ふぁ") ("fi" . "ふぃ") ("fe" . "ふぇ") ("fo" . "ふぉ")
    ("xya" . "ゃ") ("xyu" . "ゅ") ("xyo" . "ょ")
    ("lya" . "ゃ") ("lyu" . "ゅ") ("lyo" . "ょ")
    ("xtu" . "っ") ("xtsu" . "っ") ("ltu" . "っ") ("ltsu" . "っ")
    ("xwa" . "ゎ") ("lwa" . "ゎ")
    ("-" . "ー") ("," . "、") ("." . "。"))
  "Keys that do not fit the regular rows.")

(defconst ffime-kana--table
  (let ((table (make-hash-table :test #'equal)))
    (pcase-dolist (`(,consonant ,kana) ffime-kana--rows)
      (cl-loop for vowel across "aiueo" for letter across kana
               do (puthash (concat consonant (string vowel)) (string letter) table)))
    (pcase-dolist (`(,prefix . ,base) ffime-kana--yoon-prefixes)
      (cl-loop for (vowel . small) in '((?a . "ゃ") (?u . "ゅ") (?o . "ょ") (?e . "ぇ"))
               do (puthash (concat prefix (string vowel)) (concat base small) table)))
    (pcase-dolist (`(,key . ,kana) ffime-kana--single)
      (puthash key kana table))
    table)
  "Romaji key -> kana.")

(defconst ffime-kana--prefixes
  (let ((prefixes (make-hash-table :test #'equal)))
    (maphash (lambda (key _)
               (dotimes (n (1- (length key)))
                 (puthash (substring key 0 (1+ n)) t prefixes)))
             ffime-kana--table)
    prefixes)
  "Every proper prefix of a key: input that may still become a kana.")

;;; Romaji -> kana

(defun ffime-kana--vowel-or-y-p (char)
  (and char (memq char '(?a ?i ?u ?e ?o ?y))))

(defun ffime-kana--doubling-p (char)
  (memq char (string-to-list "bcdfghjkmpqrstvwz")))

(defun ffime-kana-romaji (keys)
  "Convert the romaji string KEYS.  Return (HIRAGANA . PENDING).
PENDING is the tail of KEYS that may still become a kana, or nil."
  (let ((i 0) (n (length keys)) (out "") (pending nil))
    (cl-flet ((emit (kana width) (setq out (concat out kana)) (cl-incf i width)))
      (while (and (< i n) (not pending))
        (let ((c (aref keys i))
              (next (and (< (1+ i) n) (aref keys (1+ i))))
              (after (and (< (+ i 2) n) (aref keys (+ i 2)))))
          (cond
           ((and (eq c ?n) (null next)) (emit "ん" 1))
           ((and (eq c ?n) (eq next ?')) (emit "ん" 2))
           ;; nn is ん, but in nna the first n is ん and the second starts na.
           ((and (eq c ?n) (eq next ?n))
            (emit "ん" (if (ffime-kana--vowel-or-y-p after) 1 2)))
           ((and (eq c ?n) (not (ffime-kana--vowel-or-y-p next))) (emit "ん" 1))
           ((and next (eq c next) (ffime-kana--doubling-p c)) (emit "っ" 1))
           ((and (eq c ?t) (eq next ?c) (eq after ?h)) (emit "っ" 1))
           (t
            (let ((len (min 4 (- n i))) (hit nil))
              (while (and (> len 0)
                          (not (setq hit (gethash (substring keys i (+ i len))
                                                  ffime-kana--table))))
                (cl-decf len))
              (cond
               (hit (emit hit len))
               ((gethash (substring keys i) ffime-kana--prefixes)
                (setq pending (substring keys i)))
               (t (emit (string c) 1)))))))))
    (cons out pending)))

(defun ffime-kana-parse (keys)
  "Parse romaji KEYS into (SLOTS . PENDING) for the conversion composer."
  (pcase-let ((`(,kana . ,pending) (ffime-kana-romaji keys)))
    (cons (mapcar (lambda (char)
                    (list (make-ffime-token :text (string char) :type 'kana)))
                  kana)
          pending)))

(defun ffime-kana-katakana (string)
  "Return STRING with hiragana changed to katakana."
  (apply #'string (mapcar (lambda (char)
                            (if (<= #x3041 char #x3096) (+ char #x60) char))
                          string)))

(defun ffime-kana-committed-text (composer)
  "Return what RET commits: the kana typed so far plus any pending romaji."
  (concat (mapconcat (lambda (slot) (ffime-token-text (car slot)))
                     (ffime-conversion-composer-slots composer) "")
          (or (ffime-conversion-composer-pending composer) "")))

;;; Kana -> candidates

(cl-defstruct ffime-kana-converter
  dictionary
  (limit 200))   ; cap on completion entries collected

(defun ffime-kana--segmentation-candidates (dictionary units)
  "Return a list of one candidate: UNITS cut into the best chain of words, or nil."
  (when-let* ((words (ffime-segment dictionary units)))
    (list (make-ffime-candidate
           :phrase (mapconcat #'ffime-entry-phrase words "")
           :transcription (string-join
                           (delq nil (mapcar #'ffime-entry-transcription words)) " ")
           :score 0
           :annotation (string-join (mapcar #'ffime-entry-phrase words) "|")
           :source 'segmentation))))

(cl-defmethod ffime-convert ((converter ffime-kana-converter) input)
  (let* ((dictionary (ffime-kana-converter-dictionary converter))
         (units (mapcar (lambda (slot) (ffime-token-text (car slot))) input))
         (reading (apply #'concat units))
         (exact (ffime-dictionary-exact dictionary units))
         (completions (cl-remove-if
                       (lambda (entry) (memq entry exact))
                       (ffime-dictionary-prefix dictionary units
                                                (ffime-kana-converter-limit converter)))))
    (ffime-candidates-dedupe
     (append (ffime-candidates-from-entries exact)
             (ffime-kana--segmentation-candidates dictionary units)
             (list (make-ffime-candidate :phrase reading :score 0 :source 'hiragana)
                   (make-ffime-candidate :phrase (ffime-kana-katakana reading)
                                         :score 0 :source 'katakana))
             (ffime-candidates-from-entries completions)))))

(provide 'ffime-engine-kana)
;;; ffime-engine-kana.el ends here
